-- src/lua/endpoints/cash_out.lua

-- ==========================================================================
-- CashOut Endpoint Params
-- ==========================================================================

---@class Request.Endpoint.CashOut.Params

-- ==========================================================================
-- CashOut Endpoint
-- ==========================================================================

---@type Endpoint
return {

  name = "cash_out",

  description = "Cash out and collect round rewards",

  schema = {},

  requires_state = { G.STATES.ROUND_EVAL },

  ---@param _ Request.Endpoint.CashOut.Params
  ---@param send_response fun(response: Response.Endpoint)
  execute = function(_, send_response)
    sendDebugMessage("Init cash_out()", "BB.ENDPOINTS")
    local req_sock = BB_SERVER and BB_SERVER.client_socket

    if G and (G.OVERLAY_MENU ~= nil or (G.SETTINGS and G.SETTINGS.paused)) then
      send_response({
        message = "Game is paused or an overlay menu is open",
        name = BB_ERROR_NAMES.INVALID_STATE,
      })
      return
    end

    local has_cash_out_button = false
    if G and G.I and G.I.UIBOX then
      for _, b in ipairs(G.I.UIBOX) do
        if b and b.get_UIE_by_ID and b:get_UIE_by_ID("cash_out_button") then
          has_cash_out_button = true
          break
        end
      end
    end
    if not (G and G.round_eval and has_cash_out_button) then
      send_response({
        message = "Round evaluation is still in progress",
        name = BB_ERROR_NAMES.INVALID_STATE,
      })
      return
    end

    G.FUNCS.cash_out({ config = {} })

    local num_items = function(area)
      local count = 0
      if area and area.cards then
        for _, v in ipairs(area.cards) do
          if v.children.buy_button and v.children.buy_button.definition then
            count = count + 1
          end
        end
      end
      return count
    end

    -- Wait for SHOP state after state transition completes
    G.E_MANAGER:add_event(Event({
      trigger = "condition",
      blocking = false,
      func = function()
        if req_sock and BB_SERVER and BB_SERVER.client_socket ~= req_sock then
          return true
        end
        local done = false
        if G.STATE == G.STATES.SHOP and G.STATE_COMPLETE then
          done = num_items(G.shop_booster) > 0 or num_items(G.shop_jokers) > 0 or num_items(G.shop_vouchers) > 0
          if done then
            sendDebugMessage("Return cash_out() - reached SHOP state", "BB.ENDPOINTS")
            send_response(BB_GAMESTATE.get_gamestate())
            return done
          end
        end
        return done
      end,
    }))
  end,
}
