-- src/lua/endpoints/dismiss_unlock.lua

local BB_HELPERS = assert(SMODS.load_file("src/lua/utils/helpers.lua"))()

-- ==========================================================================
-- Dismiss Unlock Endpoint Params
-- ==========================================================================

---@class Request.Endpoint.DismissUnlock.Params

-- ==========================================================================
-- Dismiss Unlock Endpoint
-- ==========================================================================

---@type Endpoint
return {

  name = "dismiss_unlock",

  description = "Dismiss any active Joker, Voucher, or Deck unlock overlay dialogues",

  schema = {},

  requires_state = nil,

  ---@param _ Request.Endpoint.DismissUnlock.Params
  ---@param send_response fun(response: Response.Endpoint)
  execute = function(_, send_response)
    sendDebugMessage("Init dismiss_unlock()", "BB.ENDPOINTS")
    local req_sock = BB_SERVER and BB_SERVER.client_socket

    if G and G.OVERLAY_MENU ~= nil and not BB_HELPERS.is_unlock_overlay_open() then
      send_response({
        message = "Current overlay menu is not an unlock dialogue",
        name = BB_ERROR_NAMES.INVALID_STATE,
      })
      return
    end

    if not BB_HELPERS.is_unlock_overlay_open() and not BB_HELPERS.has_pending_unlocks() then
      sendDebugMessage("Return dismiss_unlock() - no unlock overlay open", "BB.ENDPOINTS")
      send_response(BB_GAMESTATE.get_gamestate({ extended = true }))
      return
    end

    G.E_MANAGER:add_event(Event({
      no_delete = true,
      pause_force = true,
      trigger = "condition",
      blocking = false,
      blockable = false,
      func = function()
        if req_sock and BB_SERVER and BB_SERVER.client_socket ~= req_sock then
          return true
        end
        if G and G.OVERLAY_MENU ~= nil and not BB_HELPERS.is_unlock_overlay_open() then
          send_response({
            message = "Current overlay menu is not an unlock dialogue",
            name = BB_ERROR_NAMES.INVALID_STATE,
          })
          return true
        end
        if BB_HELPERS.step_dismiss_unlock_overlay() then
          return false
        end
        local frame_locked = G.CONTROLLER and G.CONTROLLER.locks and G.CONTROLLER.locks.frame
        local done = not frame_locked
        if done then
          sendDebugMessage("Return dismiss_unlock()", "BB.ENDPOINTS")
          send_response(BB_GAMESTATE.get_gamestate({ extended = true }))
        end
        return done
      end,
    }))
  end,
}
