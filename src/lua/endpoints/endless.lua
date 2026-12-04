-- src/lua/endpoints/endless.lua

-- ==========================================================================
-- Endless Endpoint Params
-- ==========================================================================

---@class Request.Endpoint.Endless.Params

-- ==========================================================================
-- Endless Endpoint
-- ==========================================================================

---@type Endpoint
return {

  name = "endless",

  description = "Dismiss the Ante 8 win overlay to enter Endless Mode",

  schema = {},

  requires_state = { G.STATES.ROUND_EVAL },

  ---@param _ Request.Endpoint.Endless.Params
  ---@param send_response fun(response: Response.Endpoint)
  execute = function(_, send_response)
    sendDebugMessage("Init endless()", "BB.ENDPOINTS")
    local req_sock = BB_SERVER and BB_SERVER.client_socket

    if not (G and G.GAME and G.GAME.won == true) then
      send_response({
        message = "Cannot enter Endless Mode before winning Ante 8",
        name = BB_ERROR_NAMES.INVALID_STATE,
      })
      return
    end

    if G.OVERLAY_MENU == nil then
      if G.SETTINGS and G.SETTINGS.paused then
        send_response({
          message = "Game is paused",
          name = BB_ERROR_NAMES.INVALID_STATE,
        })
        return
      end
      sendDebugMessage("Return endless() - already dismissed", "BB.ENDPOINTS")
      send_response(BB_GAMESTATE.get_gamestate({ extended = true }))
      return
    end

    local overlay_id = G.OVERLAY_MENU.config and G.OVERLAY_MENU.config.id
    if overlay_id ~= "you_win_UI" then
      send_response({
        message = "Expected win overlay menu (you_win_UI), got: " .. tostring(overlay_id),
        name = BB_ERROR_NAMES.INVALID_STATE,
      })
      return
    end

    G.FUNCS.exit_overlay_menu()

    G.E_MANAGER:add_event(Event({
      no_delete = true,
      trigger = "condition",
      blocking = false,
      blockable = false,
      created_on_pause = true,
      func = function()
        if req_sock and BB_SERVER and BB_SERVER.client_socket ~= req_sock then
          return true
        end
        local done = G.OVERLAY_MENU == nil and not (G.SETTINGS and G.SETTINGS.paused)
        if done then
          sendDebugMessage("Return endless()", "BB.ENDPOINTS")
          send_response(BB_GAMESTATE.get_gamestate({ extended = true }))
        end
        return done
      end,
    }))
  end,
}
