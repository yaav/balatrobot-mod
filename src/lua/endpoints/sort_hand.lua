-- src/lua/endpoints/sort_hand.lua

-- ==========================================================================
-- Sort Hand Endpoint Params
-- ==========================================================================

---@class Request.Endpoint.SortHand.Params
---@field mode string Sort mode: "rank" or "suit"

-- ==========================================================================
-- Sort Hand Endpoint
-- ==========================================================================

---@type Endpoint
return {

  name = "sort_hand",

  description = "Sort cards in hand by rank or suit",

  schema = {
    mode = {
      type = "string",
      required = true,
      description = "Sort mode: 'rank' or 'suit'",
    },
  },

  requires_state = { G.STATES.SELECTING_HAND, G.STATES.SMODS_BOOSTER_OPENED },

  ---@param args Request.Endpoint.SortHand.Params
  ---@param send_response fun(response: Response.Endpoint)
  execute = function(args, send_response)
    sendDebugMessage("Init sort_hand()", "BB.ENDPOINTS")
    local req_sock = BB_SERVER and BB_SERVER.client_socket

    if args.mode ~= "rank" and args.mode ~= "suit" then
      send_response({
        message = "Invalid sort mode: must be 'rank' or 'suit'",
        name = BB_ERROR_NAMES.BAD_REQUEST,
      })
      return
    end

    if not G.hand or not G.hand.cards then
      send_response({
        message = "No hand available to sort",
        name = BB_ERROR_NAMES.NOT_ALLOWED,
      })
      return
    end

    if G.STATE == G.STATES.SMODS_BOOSTER_OPENED and #G.hand.cards == 0 then
      send_response({
        message = "No cards to sort. You can only sort hand in Arcana and Spectral packs.",
        name = BB_ERROR_NAMES.NOT_ALLOWED,
      })
      return
    end

    if args.mode == "rank" then
      G.FUNCS.sort_hand_value(nil)
    else
      G.FUNCS.sort_hand_suit(nil)
    end

    G.E_MANAGER:add_event(Event({
      trigger = "condition",
      blocking = false,
      func = function()
        if req_sock and BB_SERVER and BB_SERVER.client_socket ~= req_sock then
          return true
        end
        local done = (G.STATE == G.STATES.SELECTING_HAND or G.STATE == G.STATES.SMODS_BOOSTER_OPENED)
          and G.hand ~= nil
        if done then
          sendDebugMessage("Return sort_hand()", "BB.ENDPOINTS")
          send_response(BB_GAMESTATE.get_gamestate())
          return true
        end
        return false
      end,
    }))
  end,
}
