-- src/lua/endpoints/profile_progress.lua

-- ==========================================================================
-- Profile Progress Endpoint Params
-- ==========================================================================

---@class Request.Endpoint.ProfileProgress.Params

-- ==========================================================================
-- Profile Progress Endpoint Utils
-- ==========================================================================

local CANONICAL_DECKS = {
  { order = 1, key = "b_red", deck = "RED" },
  { order = 2, key = "b_blue", deck = "BLUE" },
  { order = 3, key = "b_yellow", deck = "YELLOW" },
  { order = 4, key = "b_green", deck = "GREEN" },
  { order = 5, key = "b_black", deck = "BLACK" },
  { order = 6, key = "b_magic", deck = "MAGIC" },
  { order = 7, key = "b_nebula", deck = "NEBULA" },
  { order = 8, key = "b_ghost", deck = "GHOST" },
  { order = 9, key = "b_abandoned", deck = "ABANDONED" },
  { order = 10, key = "b_checkered", deck = "CHECKERED" },
  { order = 11, key = "b_zodiac", deck = "ZODIAC" },
  { order = 12, key = "b_painted", deck = "PAINTED" },
  { order = 13, key = "b_anaglyph", deck = "ANAGLYPH" },
  { order = 14, key = "b_plasma", deck = "PLASMA" },
  { order = 15, key = "b_erratic", deck = "ERRATIC" },
}

local CANONICAL_STAKES = {
  { num = 1, key = "stake_white" },
  { num = 2, key = "stake_red" },
  { num = 3, key = "stake_green" },
  { num = 4, key = "stake_black" },
  { num = 5, key = "stake_blue" },
  { num = 6, key = "stake_purple" },
  { num = 7, key = "stake_orange" },
  { num = 8, key = "stake_gold" },
}

-- ==========================================================================
-- Profile Progress Endpoint
-- ==========================================================================

---@type Endpoint
return {

  name = "profile_progress",

  description = "Return unlocked decks and won stakes for the active Balatro profile",

  schema = {},

  requires_state = nil,

  ---@param _ Request.Endpoint.ProfileProgress.Params
  ---@param send_response fun(response: Response.Endpoint)
  execute = function(_, send_response)
    sendDebugMessage("Init profile_progress()", "BB.ENDPOINTS")

    local profile_idx = (G and G.SETTINGS and G.SETTINGS.profile) or 1
    local profile = (G and G.PROFILES and G.PROFILES[profile_idx]) or {}
    local all_unlocked = (profile.all_unlocked == true)
    local deck_usage = profile.deck_usage or {}
    local centers = (G and G.P_CENTERS) or {}

    local decks = {}
    for _, entry in ipairs(CANONICAL_DECKS) do
      local center = centers[entry.key]
      local unlocked = all_unlocked or (center ~= nil and center.unlocked == true)
      local usage = deck_usage[entry.key]
      local wins_by_num = (type(usage) == "table" and type(usage.wins) == "table") and usage.wins or {}
      local wins_by_key = (type(usage) == "table" and type(usage.wins_by_key) == "table") and usage.wins_by_key or {}

      local won_stakes = {}
      for _, s in ipairs(CANONICAL_STAKES) do
        local n_wins = tonumber(wins_by_num[s.num]) or 0
        local k_wins = tonumber(wins_by_key[s.key]) or 0
        if n_wins > 0 or k_wins > 0 then
          won_stakes[#won_stakes + 1] = s.num
        end
      end

      decks[#decks + 1] = {
        deck = entry.deck,
        key = entry.key,
        order = entry.order,
        unlocked = unlocked,
        won_stakes = won_stakes,
      }
    end

    sendDebugMessage("Return profile_progress()", "BB.ENDPOINTS")
    send_response({
      profile = profile_idx,
      profile_name = profile.name or "",
      all_unlocked = all_unlocked,
      decks = decks,
    })
  end,
}
