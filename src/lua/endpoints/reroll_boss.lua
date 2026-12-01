-- src/lua/endpoints/reroll_boss.lua

-- ==========================================================================
-- Reroll Boss Endpoint Params
-- ==========================================================================

---@class Request.Endpoint.RerollBoss.Params

-- ==========================================================================
-- Reroll Boss Endpoint
-- ==========================================================================

---@type Endpoint
return {

  name = "reroll_boss",

  description = "Reroll the current Ante Boss Blind using Director's Cut or Retcon",

  schema = {},

  requires_state = { G.STATES.BLIND_SELECT },

  ---@param _ Request.Endpoint.RerollBoss.Params
  ---@param send_response fun(response: Response.Endpoint)
  execute = function(_, send_response)
    sendDebugMessage("Init reroll_boss()", "BB.ENDPOINTS")
    local req_sock = BB_SERVER and BB_SERVER.client_socket

    if G.CONTROLLER and G.CONTROLLER.locks and G.CONTROLLER.locks.boss_reroll then
      send_response({
        message = "Boss reroll is already in progress",
        name = BB_ERROR_NAMES.INVALID_STATE,
      })
      return
    end

    local used_vouchers = G.GAME and G.GAME.used_vouchers or {}
    local boss_rerolled = G.GAME and G.GAME.round_resets and G.GAME.round_resets.boss_rerolled
    local has_voucher = used_vouchers["v_retcon"] or (used_vouchers["v_directors_cut"] and not boss_rerolled)
    if not has_voucher then
      send_response({
        message = "Cannot reroll Boss Blind without Retcon or unused Director's Cut",
        name = BB_ERROR_NAMES.NOT_ALLOWED,
      })
      return
    end

    local available_money = (G.GAME and G.GAME.dollars or 0) - (G.GAME and G.GAME.bankrupt_at or 0)
    if available_money < 10 then
      send_response({
        message = "Not enough dollars to reroll Boss Blind. Available: " .. available_money .. ", Required: 10",
        name = BB_ERROR_NAMES.NOT_ALLOWED,
      })
      return
    end

    if not G.blind_select_opts or not G.blind_select_opts.boss then
      send_response({
        message = "Boss blind select option is not available",
        name = BB_ERROR_NAMES.INVALID_STATE,
      })
      return
    end

    G.FUNCS.reroll_boss(nil)

    G.E_MANAGER:add_event(Event({
      trigger = "condition",
      blocking = false,
      func = function()
        if req_sock and BB_SERVER and BB_SERVER.client_socket ~= req_sock then
          return true
        end
        local boss_locked = G.CONTROLLER and G.CONTROLLER.locks and G.CONTROLLER.locks.boss_reroll
        local done = (
          G.STATE == G.STATES.BLIND_SELECT
          and not boss_locked
          and G.blind_select_opts ~= nil
          and G.blind_select_opts.boss ~= nil
        )
        if done then
          sendDebugMessage("Return reroll_boss()", "BB.ENDPOINTS")
          send_response(BB_GAMESTATE.get_gamestate())
          return true
        end
        return false
      end,
    }))
  end,
}
