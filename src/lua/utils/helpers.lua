-- src/lua/utils/helpers.lua
-- Shared readiness and lock helpers for BalatroBot endpoints.

local M = {}

---@return boolean
function M.is_anim_busy()
  return (G.play and G.play.cards and #G.play.cards > 0)
    or (G.CONTROLLER and G.CONTROLLER.locked == true)
    or (G.GAME and G.GAME.STOP_USE and G.GAME.STOP_USE > 0)
    or false
end

---@return boolean
function M.has_triggered_tag_lock()
  if G.GAME and G.GAME.tags and G.CONTROLLER and G.CONTROLLER.locks then
    for _, tag in ipairs(G.GAME.tags) do
      if tag and tag.triggered and tag.ID and G.CONTROLLER.locks[tag.ID] then
        return true
      end
    end
  end
  return false
end

---@return boolean
function M.is_opened_pack_ready()
  return G.pack_cards ~= nil
    and not G.pack_cards.REMOVED
    and G.pack_cards.cards ~= nil
    and G.pack_cards.cards[1] ~= nil
    and G.STATE_COMPLETE == true
    and G.STATE == G.STATES.SMODS_BOOSTER_OPENED
    and not M.is_anim_busy()
end

---@return boolean
function M.pack_needs_hand()
  local booster_center = SMODS
    and SMODS.OPENED_BOOSTER
    and SMODS.OPENED_BOOSTER.config
    and SMODS.OPENED_BOOSTER.config.center
  if booster_center ~= nil then
    return booster_center.draw_hand == true
  end
  local first_card = G.pack_cards and G.pack_cards.cards and G.pack_cards.cards[1]
  local pack_key = first_card and first_card.ability and first_card.ability.set
  local first_key = first_card and first_card.config and first_card.config.center and first_card.config.center.key
  return pack_key == "Tarot" or (pack_key == "Spectral" and first_key ~= "c_black_hole")
end

---@param allow_partial boolean?
---@return boolean
function M.is_pack_hand_ready(allow_partial)
  local hand_limit = G.hand and G.hand.config and G.hand.config.card_limit or 8
  local deck_empty = (G.deck and G.deck.config and G.deck.config.card_count or 0) == 0
  local count_ok = G.hand ~= nil
    and not G.hand.REMOVED
    and G.hand.cards ~= nil
    and (allow_partial == true or #G.hand.cards >= hand_limit or deck_empty)
  if not (count_ok and G.hand.T and G.hand.T.x) then
    return false
  end
  return #G.hand.cards == 0 or (G.hand.cards[1] ~= nil and G.hand.cards[1].T ~= nil and G.hand.cards[1].T.x ~= nil)
end

---@return boolean
function M.is_win_overlay_open()
  local menu = G and G.OVERLAY_MENU
  if not menu then
    return false
  end
  if menu.config and menu.config.id == "you_win_UI" then
    return true
  end
  if menu.UIRoot and menu.UIRoot.config and menu.UIRoot.config.id == "you_win_UI" then
    return true
  end
  if menu.definition and menu.definition.config and menu.definition.config.id == "you_win_UI" then
    return true
  end
  if menu.get_UIE_by_ID and menu:get_UIE_by_ID("you_win_UI") ~= nil then
    return true
  end
  return false
end

---@return boolean
function M.is_unlock_overlay_open()
  local menu = G and G.OVERLAY_MENU
  if not menu then
    return false
  end
  if menu.joker_unlock_table ~= nil then
    return true
  end
  if menu.get_UIE_by_ID then
    local back_btn = menu:get_UIE_by_ID("overlay_menu_back_button")
    if back_btn and back_btn.config and back_btn.config.button == "continue_unlock" then
      return true
    end
  end
  return false
end

---@return boolean
function M.has_pending_unlocks()
  local q = G and G.E_MANAGER and G.E_MANAGER.queues and G.E_MANAGER.queues.unlock
  return type(q) == "table" and #q > 0
end

---@return boolean still_pending
function M.step_dismiss_unlock_overlay()
  local menu = G and G.OVERLAY_MENU
  if menu and M.is_unlock_overlay_open() then
    -- Let at least one full EventManager pass run before closing so UI_definitions.lua's
    -- immediate `G.OVERLAY_MENU.joker_unlock_table = card.ID` event finishes safely.
    menu._bb_unlock_ticks = (menu._bb_unlock_ticks or 0) + 1
    if menu._bb_unlock_ticks < 2 then
      return true
    end
    if G.FUNCS and G.FUNCS.exit_overlay_menu then
      G.FUNCS.exit_overlay_menu()
    end
    if G.CONTROLLER and G.CONTROLLER.mod_cursor_context_layer then
      G.CONTROLLER:mod_cursor_context_layer(-2000)
    end
    return true
  end
  return M.has_pending_unlocks()
end

return M
