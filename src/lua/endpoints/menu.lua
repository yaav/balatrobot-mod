-- src/lua/endpoints/menu.lua

local BB_HELPERS = assert(SMODS.load_file("src/lua/utils/helpers.lua"))()

-- ==========================================================================
-- Menu Endpoint Params
-- ==========================================================================

---@class Request.Endpoint.Menu.Params

-- ==========================================================================
-- Menu Endpoint
-- ==========================================================================

---@type Endpoint
return {

  name = "menu",

  description = "Return to the main menu from any game state",

  schema = {},

  requires_state = nil,

  ---@param _ Request.Endpoint.Menu.Params
  ---@param send_response fun(response: Response.Endpoint)
  execute = function(_, send_response)
    sendDebugMessage("Init menu()", "BB.ENDPOINTS")
    local req_sock = BB_SERVER and BB_SERVER.client_socket
    if G.STATE ~= nil and G.STATE ~= G.STATES.MENU and G.STATE ~= G.STATES.SPLASH then
      G.FUNCS.go_to_menu({})
    end

    -- Wait for menu state using Balatro's Event Manager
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
        if BB_HELPERS.is_unlock_overlay_open() then
          BB_HELPERS.dismiss_unlock_overlays()
        end
        local done = G.STATE == G.STATES.MENU
          and G.MAIN_MENU_UI ~= nil
          and not BB_HELPERS.is_unlock_overlay_open()

        if done then
          sendDebugMessage("Return menu()", "BB.ENDPOINTS")
          local state_data = BB_GAMESTATE.get_gamestate({ extended = true })
          send_response(state_data)
        end

        return done
      end,
    }))
  end,
}
