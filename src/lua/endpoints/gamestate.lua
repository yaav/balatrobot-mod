-- src/lua/endpoints/gamestate.lua

-- ==========================================================================
-- Gamestate Endpoint Params
-- ==========================================================================

---@class Request.Endpoint.Gamestate.Params
---@field extended boolean? include extended run counters, tags, and pack_choices

-- ==========================================================================
-- Gamestate Endpoint
-- ==========================================================================

---@type Endpoint
return {

  name = "gamestate",

  description = "Get current game state",

  schema = {
    extended = {
      type = "boolean",
      required = false,
      description = "Include extended run counters, tags, and pack_choices",
    },
  },

  requires_state = nil,

  ---@param args Request.Endpoint.Gamestate.Params
  ---@param send_response fun(response: Response.Endpoint)
  execute = function(args, send_response)
    sendDebugMessage("Init gamestate()", "BB.ENDPOINTS")
    local state_data = BB_GAMESTATE.get_gamestate({ extended = args and args.extended == true })
    sendDebugMessage("Return gamestate()", "BB.ENDPOINTS")
    send_response(state_data)
  end,
}
