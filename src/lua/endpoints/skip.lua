-- src/lua/endpoints/skip.lua

local BB_HELPERS = assert(SMODS.load_file("src/lua/utils/helpers.lua"))()

-- ==========================================================================
-- Skip Endpoint Params
-- ==========================================================================

---@class Request.Endpoint.Skip.Params

-- ==========================================================================
-- Skip Endpoint
-- ==========================================================================

---@type Endpoint
return {

  name = "skip",

  description = "Skip the current blind (Small or Big only, not Boss)",

  schema = {},

  requires_state = { G.STATES.BLIND_SELECT },

  ---@param _ Request.Endpoint.Skip.Params
  ---@param send_response fun(response: Response.Endpoint)
  execute = function(_, send_response)
    sendDebugMessage("Init skip()", "BB.ENDPOINTS")

    -- Get the current blind on deck (similar to select endpoint)
    local current_blind = G.GAME.blind_on_deck
    assert(current_blind ~= nil, "skip() called with no blind on deck")
    local current_blind_key = string.lower(current_blind)
    local blind = BB_GAMESTATE.get_blinds_info()[current_blind_key]
    assert(blind ~= nil, "skip() blind not found: " .. current_blind)

    if blind.type == "BOSS" then
      sendDebugMessage("skip() cannot skip Boss blind: " .. current_blind, "BB.ENDPOINTS")
      send_response({
        message = "Cannot skip Boss blind",
        name = BB_ERROR_NAMES.NOT_ALLOWED,
      })
      return
    end

    -- Get the skip button from the tag element
    local blind_pane = G.blind_select_opts[current_blind_key]
    assert(blind_pane ~= nil, "skip() blind pane not found: " .. current_blind)
    local tag_element = blind_pane:get_UIE_by_ID("tag_" .. current_blind)
    assert(tag_element ~= nil, "skip() tag element not found: " .. current_blind)
    local skip_button = tag_element.children[2]
    assert(skip_button ~= nil, "skip() skip button not found: " .. current_blind)

    local skipped_tag_name = blind.tag_name or ""
    local is_pack_tag = (
      skipped_tag_name == "Charm Tag"
      or skipped_tag_name == "Meteor Tag"
      or skipped_tag_name == "Ethereal Tag"
      or skipped_tag_name == "Standard Tag"
      or skipped_tag_name == "Buffoon Tag"
    )
    local req_sock = BB_SERVER and BB_SERVER.client_socket

    -- Execute blind skip
    G.FUNCS.skip_blind(skip_button)

    -- Wait for the skip to complete (non-blocking so Tag:yep and booster open events can run)
    G.E_MANAGER:add_event(Event({
      trigger = "condition",
      blocking = false,
      func = function()
        if req_sock and BB_SERVER and BB_SERVER.client_socket ~= req_sock then
          return true
        end

        -- Wait for any triggered immediate/new_blind_choice tag (Top-up, Boss, Pack, etc.) to release its lock
        if BB_HELPERS.has_triggered_tag_lock() then
          return false
        end

        -- Case 1: Pack Skip Tag opened a booster pack
        if G.STATE == G.STATES.SMODS_BOOSTER_OPENED then
          if BB_HELPERS.is_opened_pack_ready() then
            local ready = not BB_HELPERS.pack_needs_hand() or BB_HELPERS.is_pack_hand_ready(false)
            if ready then
              sendDebugMessage("Return skip() after pack tag opened", "BB.ENDPOINTS")
              send_response(BB_GAMESTATE.get_gamestate())
              return true
            end
          end
          return false
        end

        if is_pack_tag then
          return false
        end

        -- Case 2: Normal tag or Boss Tag completed back in BLIND_SELECT
        local blinds = BB_GAMESTATE.get_blinds_info()
        local boss_locked = G.CONTROLLER and G.CONTROLLER.locks and G.CONTROLLER.locks.boss_reroll
        local done = (
          G.STATE == G.STATES.BLIND_SELECT
          and G.GAME.blind_on_deck ~= nil
          and G.blind_select_opts ~= nil
          and blinds[current_blind_key].status == "SKIPPED"
          and not boss_locked
          and not G.from_boss_tag
          and not BB_HELPERS.is_anim_busy()
        )
        if done then
          sendDebugMessage("Return skip()", "BB.ENDPOINTS")
          local state_data = BB_GAMESTATE.get_gamestate()
          send_response(state_data)
        end

        return done
      end,
    }))
  end,
}
