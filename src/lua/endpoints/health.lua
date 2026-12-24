-- src/lua/endpoints/health.lua

-- ==========================================================================
-- Health Endpoint Params
-- ==========================================================================

---@class Request.Endpoint.Health.Params

-- ==========================================================================
-- Health Endpoint
-- ==========================================================================

---@type Endpoint
return {

  name = "health",

  description = "Health check endpoint for connection testing",

  schema = {},

  requires_state = nil,

  ---@param _ Request.Endpoint.Health.Params
  ---@param send_response fun(response: Response.Endpoint)
  execute = function(_, send_response)
    sendDebugMessage("Init health()", "BB.ENDPOINTS")
    sendDebugMessage("Return health()", "BB.ENDPOINTS")
    send_response({
      status = "ok",
      capabilities = {
        "buy_and_use",
        "reroll_boss",
        "pack_skip_tags",
        "negative_full_slots",
        "pack_sell_use",
        "blind_select_rearrange",
        "aura_use",
        "extended_gamestate",
        "profile_progress",
        "endless",
        "dismiss_unlock",
        "joker_triggers",
        "sort_hand",
      },
    })
  end,
}
