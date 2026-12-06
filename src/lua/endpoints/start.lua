-- src/lua/endpoints/start.lua

local BB_HELPERS = assert(SMODS.load_file("src/lua/utils/helpers.lua"))()

-- ==========================================================================
-- Start Endpoint Params
-- ==========================================================================

---@class Request.Endpoint.Start.Params
---@field deck Deck deck enum value (e.g., "RED", "BLUE", "YELLOW")
---@field stake Stake stake enum value (e.g., "WHITE", "RED", "GREEN", "BLACK", "BLUE", "PURPLE", "ORANGE", "GOLD")
---@field seed string? optional seed for the run

-- ==========================================================================
-- Start Endpoint Utils
-- ==========================================================================

local DECK_ENUM_TO_NAME = {
  RED = "Red Deck",
  BLUE = "Blue Deck",
  YELLOW = "Yellow Deck",
  GREEN = "Green Deck",
  BLACK = "Black Deck",
  MAGIC = "Magic Deck",
  NEBULA = "Nebula Deck",
  GHOST = "Ghost Deck",
  ABANDONED = "Abandoned Deck",
  CHECKERED = "Checkered Deck",
  ZODIAC = "Zodiac Deck",
  PAINTED = "Painted Deck",
  ANAGLYPH = "Anaglyph Deck",
  PLASMA = "Plasma Deck",
  ERRATIC = "Erratic Deck",
}

local STAKE_ENUM_TO_NUMBER = {
  WHITE = 1,
  RED = 2,
  GREEN = 3,
  BLACK = 4,
  BLUE = 5,
  PURPLE = 6,
  ORANGE = 7,
  GOLD = 8,
}

-- ==========================================================================
-- Start Endpoint
-- ==========================================================================

local function ensure_start_seed_hook()
  if _G._BB_HOOKED_START_SEED or type(generate_starting_seed) ~= "function" then
    return
  end
  _G._BB_HOOKED_START_SEED = true
  local orig_generate_starting_seed = generate_starting_seed
  generate_starting_seed = function(...)
    if not _G._BB_PENDING_UNSEEDED_START then
      return orig_generate_starting_seed(...)
    end
    _G._BB_PENDING_UNSEEDED_START = false
    _G._BB_UNSEEDED_START_SEQ = (_G._BB_UNSEEDED_START_SEQ or 0) + 1
    local t_now = (love and love.timer and love.timer.getTime and love.timer.getTime()) or os.clock()
    local lm = (love and love.math and love.math.random and love.math.random()) or 0
    local mix = (os.time() % 100000)
      + (t_now % 10000) * 1000.0
      + _G._BB_UNSEEDED_START_SEQ * 7919.137
      + lm * 9973.0
    local hover = G and G.CONTROLLER and G.CONTROLLER.cursor_hover
    local prev_time = hover and hover.time
    if hover then
      hover.time = mix
    end
    local ok, seed = pcall(orig_generate_starting_seed, ...)
    if hover then
      hover.time = prev_time
    end
    if not ok then
      error(seed, 0)
    end
    return seed
  end
end

---@type Endpoint
return {

  name = "start",

  description = "Start a new game run with specified deck and stake",

  schema = {
    deck = {
      type = "string",
      required = true,
      description = "Deck enum value (e.g., 'RED', 'BLUE', 'YELLOW')",
    },
    stake = {
      type = "string",
      required = true,
      description = "Stake enum value (e.g., 'WHITE', 'RED', 'GREEN', 'BLACK', 'BLUE', 'PURPLE', 'ORANGE', 'GOLD')",
    },
    seed = {
      type = "string",
      required = false,
      description = "Optional seed for the run",
    },
  },

  requires_state = { G.STATES.MENU },

  ---@param args Request.Endpoint.Start.Params
  ---@param send_response fun(response: Response.Endpoint)
  execute = function(args, send_response)
    sendDebugMessage("Init start()", "BB.ENDPOINTS")

    -- Validate and map stake enum
    local stake_number = STAKE_ENUM_TO_NUMBER[args.stake]
    if not stake_number then
      sendDebugMessage("start() called with invalid stake enum: " .. tostring(args.stake), "BB.ENDPOINTS")
      send_response({
        message = "Invalid stake enum. Must be one of: WHITE, RED, GREEN, BLACK, BLUE, PURPLE, ORANGE, GOLD. Got: "
          .. tostring(args.stake),
        name = BB_ERROR_NAMES.BAD_REQUEST,
      })
      return
    end

    -- Validate and map deck enum
    local deck_name = DECK_ENUM_TO_NAME[args.deck]
    if not deck_name then
      sendDebugMessage("start() called with invalid deck enum: " .. tostring(args.deck), "BB.ENDPOINTS")
      send_response({
        message = "Invalid deck enum. Must be one of: RED, BLUE, YELLOW, GREEN, BLACK, MAGIC, NEBULA, GHOST, ABANDONED, CHECKERED, ZODIAC, PAINTED, ANAGLYPH, PLASMA, ERRATIC. Got: "
          .. tostring(args.deck),
        name = BB_ERROR_NAMES.BAD_REQUEST,
      })
      return
    end

    -- Reset the game (setup_run and exit_overlay_menu)
    G.FUNCS.setup_run({ config = {} })
    G.FUNCS.exit_overlay_menu()

    -- Find and set the deck using the mapped deck name
    local deck_found = false
    if G.P_CENTER_POOLS and G.P_CENTER_POOLS.Back then
      for _, deck_data in pairs(G.P_CENTER_POOLS.Back) do
        if deck_data.name == deck_name then
          sendDebugMessage("Setting deck to: " .. deck_data.name .. " (from enum: " .. args.deck .. ")", "BB.ENDPOINTS")
          G.GAME.selected_back:change_to(deck_data)
          G.GAME.viewed_back = G.GAME.viewed_back or Back(deck_data)
          G.GAME.viewed_back:change_to(deck_data)
          deck_found = true
          break
        end
      end
    end

    if not deck_found then
      sendDebugMessage("start() deck not found in game data: " .. deck_name, "BB.ENDPOINTS")
      send_response({
        message = "Deck not found in game data: " .. deck_name,
        name = BB_ERROR_NAMES.INTERNAL_ERROR,
      })
      return
    end

    -- Start the run with stake number and optional seed
    local run_params = { stake = stake_number }
    if args.seed then
      run_params.seed = args.seed
    end

    sendDebugMessage(
      "Starting run with stake="
        .. tostring(stake_number)
        .. " ("
        .. args.stake
        .. "), seed="
        .. tostring(args.seed or "none"),
      "BB.ENDPOINTS"
    )
    local req_sock = BB_SERVER and BB_SERVER.client_socket
    ensure_start_seed_hook()
    _G._BB_PENDING_UNSEEDED_START = (args.seed == nil)
    G.FUNCS.start_run(nil, run_params)

    -- Wait for run to start using Balatro's Event Manager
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
        if BB_HELPERS.step_dismiss_unlock_overlay() then
          return false
        end
        local done = (
          G.GAME.blind_on_deck ~= nil
          and G.blind_select_opts ~= nil
          and G.blind_select_opts["small"] ~= nil
          and G.blind_select_opts["small"]:get_UIE_by_ID("tag_Small") ~= nil
        )
        if done then
          sendDebugMessage("Return start()", "BB.ENDPOINTS")
          local state_data = BB_GAMESTATE.get_gamestate({ extended = true })
          send_response(state_data)
        end

        return done
      end,
    }))
  end,
}
