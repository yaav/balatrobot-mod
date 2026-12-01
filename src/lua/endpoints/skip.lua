-- src/lua/endpoints/skip.lua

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
        local triggered_tag_locked = false
        if G.GAME and G.GAME.tags and G.CONTROLLER and G.CONTROLLER.locks then
          for _, tag in ipairs(G.GAME.tags) do
            if tag and tag.triggered and tag.ID and G.CONTROLLER.locks[tag.ID] then
              triggered_tag_locked = true
              break
            end
          end
        end
        if triggered_tag_locked then
          return false
        end

        -- Case 1: Pack Skip Tag opened a booster pack
        if G.STATE == G.STATES.SMODS_BOOSTER_OPENED then
          local play_empty = not (G.play and G.play.cards and #G.play.cards > 0)
          local controller_unlocked = not (G.CONTROLLER and G.CONTROLLER.locked)
          local no_stop_use = not (G.GAME and G.GAME.STOP_USE and G.GAME.STOP_USE > 0)
          local pack_ready = (
            G.pack_cards
            and not G.pack_cards.REMOVED
            and G.pack_cards.cards
            and G.pack_cards.cards[1]
            and G.STATE_COMPLETE
            and play_empty
            and controller_unlocked
            and no_stop_use
          )
          if pack_ready then
            local booster_center = SMODS
              and SMODS.OPENED_BOOSTER
              and SMODS.OPENED_BOOSTER.config
              and SMODS.OPENED_BOOSTER.config.center
            local needs_hand
            if booster_center ~= nil then
              needs_hand = booster_center.draw_hand == true
            else
              local first_card = G.pack_cards.cards[1]
              local pack_key = first_card.ability and first_card.ability.set
              local first_key = first_card.config and first_card.config.center and first_card.config.center.key
              needs_hand = pack_key == "Tarot" or (pack_key == "Spectral" and first_key ~= "c_black_hole")
            end

            local ready = true
            if needs_hand then
              local hand_limit = G.hand and G.hand.config and G.hand.config.card_limit or 8
              local deck_empty = G.deck and G.deck.config and G.deck.config.card_count == 0
              local hand_ready = G.hand
                and not G.hand.REMOVED
                and G.hand.cards
                and (#G.hand.cards >= hand_limit or deck_empty)
                and G.hand.T
                and G.hand.T.x
              local cards_positioned = hand_ready and G.hand.cards[1] and G.hand.cards[1].T and G.hand.cards[1].T.x
              ready = hand_ready and cards_positioned
            end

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
