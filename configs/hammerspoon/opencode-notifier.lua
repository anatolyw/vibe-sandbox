
local M = {}

-- ---------- Configuration ----------

local PORT = 37421
local INTERFACE = "localhost"
local VOICE = "Samantha"
local SPEECH_RATE = "180"

local TOKEN_FILE =
    hs.configdir .. "/opencode-notifier.token"

-- ---------- State ----------

local server = nil
local menu = nil
local speechTask = nil

local running = false
local muted = hs.settings.get("opencode.notifier.muted") == true

local log = hs.logger.new("OpenCodeNotifier", "info")

-- ---------- Authentication ----------

local function readToken()
    local file = assert(io.open(TOKEN_FILE, "r"),
        "OpenCode notifier token file is missing")

    local token = file:read("*a")
    file:close()

    token = token:match("^%s*(.-)%s*$")

    assert(#token >= 32, "Invalid authentication token")

    return token
end

local token = readToken()

-- ---------- Text-to-speech ----------

local function stopSpeech()
    if speechTask and speechTask:isRunning() then
        speechTask:terminate()
    end
end

local function speak(message)
    if muted then
        return false, "Speech is muted"
    end

    if type(message) ~= "string" or
       #message == 0 or #message > 4000 then
        return false, "Invalid message"
    end

    -- Do not overlap multiple announcements.
    if speechTask and speechTask:isRunning() then
        return false, "Speech is already running"
    end

    speechTask = hs.task.new(
        "/usr/bin/say",
        function(exitCode, stdout, stderr)
            if exitCode ~= 0 then
                log.w("Speech exited: " .. exitCode)
            end
        end,
        {
            "-v", VOICE,
            "-r", SPEECH_RATE,
            "-f", "-"
        }
    )

    if not speechTask then
        return false, "Cannot create speech task"
    end

    -- Pass text via stdin, not through a shell.
    speechTask:setInput(message)

    if not speechTask:start() then
        return false, "Cannot start speech task"
    end

    return true
end

-- ---------- HTTP helpers ----------

local function response(status, data)
    return hs.json.encode(data), status, {
        ["Content-Type"] = "application/json",
        ["Cache-Control"] = "no-store"
    }
end

local function getHeader(headers, name)
    for key, value in pairs(headers or {}) do
        if key:lower() == name:lower() then
            return value
        end
    end

    return nil
end

-- ---------- HTTP request handler ----------

local function handleRequest(method, path, headers, body)

    local authorization =
        getHeader(headers, "Authorization")

    if authorization ~= "Bearer " .. token then
        return response(401, {
            error = "Unauthorized"
        })
    end

    if method == "GET" and path == "/health" then
        return response(200, {
            status = "running",
            muted = muted,
            speaking = speechTask ~= nil
                and speechTask:isRunning()
        })
    end

    if method == "POST" and path == "/notify" then

        local ok, data = pcall(hs.json.decode, body)

        if not ok or type(data) ~= "table" then
            return response(400, {
                error = "Invalid JSON"
            })
        end

        if type(data.message) ~= "string" or
           #data.message == 0 or #data.message > 4000 then
            return response(400, {
                error = "Invalid message"
            })
        end

        if muted then
            return response(200, {
                status = "muted"
            })
        end

        local accepted, err = speak(data.message)

        if not accepted then
            return response(409, {
                error = err
            })
        end

        return response(202, {
            status = "accepted"
        })
    end

    return response(404, {
        error = "Not found"
    })
end

-- ---------- Menu bar ----------

local function updateMenu()
    if not menu then
        return
    end

    if not running then
        menu:setTitle("🔴 OC")
    elseif muted then
        menu:setTitle("🔇 OC")
    else
        menu:setTitle("🔊 OC")
    end

    menu:setTooltip("OpenCode Notification Service")
end

-- ---------- Server lifecycle ----------

function M.start()
    if running then
        return
    end

    server = hs.httpserver.new(false, false)
    server:setInterface(INTERFACE)
    server:setPort(PORT)
    server:maxBodySize(8192)
    server:setCallback(handleRequest)
    server:start()

    running = true

    log.i("HTTP server start requested on port " .. PORT)

    updateMenu()
end

function M.stop()
    if server then
        server:stop()
        server = nil
    end

    stopSpeech()

    running = false

    log.i("HTTP server stopped")

    updateMenu()
end

function M.toggleMute()
    muted = not muted

    hs.settings.set("opencode.notifier.muted", muted)

    if muted then
        stopSpeech()
    end

    updateMenu()
end

-- ---------- Menu initialization ----------

function M.init()
    if menu then
        return
    end

    menu = hs.menubar.new()

    menu:setMenu(function()
        return {
            {
                title = "OpenCode Notification Service",
                disabled = true
            },
            {
                title = running
                    and "Status: Started"
                    or "Status: Stopped",
                disabled = true
            },
            {
                title = "Port: " .. PORT,
                disabled = true
            },
            { title = "-" },
            {
                title = "Start Server",
                disabled = running,
                fn = M.start
            },
            {
                title = "Stop Server",
                disabled = not running,
                fn = M.stop
            },
            { title = "-" },
            {
                title = "Mute Speech",
                checked = muted,
                fn = M.toggleMute
            },
            {
                title = "Test Speech",
                disabled = muted,
                fn = function()
                    speak("OpenCode notification service is working.")
                end
            },
            {
                title = "Stop Speech",
                fn = stopSpeech
            },
            { title = "-" },
            {
                title = "Reload Configuration",
                fn = hs.reload
            }
        }
    end)

    updateMenu()

    -- Automatically start the server.
    M.start()
end

return M

