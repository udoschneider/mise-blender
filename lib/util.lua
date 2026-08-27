local M = {}

M.release_base = "https://download.blender.org/release/"

function M.os_type()
    return RUNTIME.osType:lower()
end

function M.arch()
    return RUNTIME.archType:lower()
end

-- Returns the Blender download platform for the current host:
--   candidates: ordered list of filename tokens to match (newest naming first)
--   ext:        expected archive extension
function M.platform()
    local os = M.os_type()
    local arch = M.arch()

    if os == "darwin" then
        if arch == "arm64" then
            return { candidates = { "macos-arm64" }, ext = "dmg" }
        elseif arch == "amd64" then
            return { candidates = { "macos-x64", "macOS" }, ext = "dmg" }
        end
    elseif os == "linux" then
        if arch == "amd64" then
            return { candidates = { "linux-x64", "linux64" }, ext = "tar.xz" }
        end
    elseif os == "windows" then
        if arch == "amd64" then
            return { candidates = { "windows-x64", "windows64" }, ext = "zip" }
        elseif arch == "arm64" then
            return { candidates = { "windows-arm64" }, ext = "zip" }
        end
    end

    error("Unsupported platform: " .. os .. "/" .. arch)
end

-- Parses the sha256 file body and returns (sha256, filename) for the first
-- line whose filename has the expected extension and matches one of the
-- candidate platform tokens.
function M.find_download(body, candidates, ext)
    local ext_pattern = "%." .. ext:gsub("%.", "%%.") .. "$"

    for line in body:gmatch("[^\r\n]+") do
        local sha, fname = line:match("^(%x+)%s+(%S+)$")
        if fname and fname:match(ext_pattern) then
            for _, tok in ipairs(candidates) do
                if fname:find(tok, 1, true) then
                    return sha, fname
                end
            end
        end
    end

    return nil, nil
end

-- Splits a Blender version into numeric components plus a trailing letter
-- suffix (e.g. "2.79a" -> {2,79}, "a"; "4.4.3" -> {4,4,3}, "").
function M.split_version(v)
    local parts = {}
    for p in v:gmatch("%d+") do
        parts[#parts + 1] = tonumber(p)
    end
    local letter = v:match("%d(%a)$") or ""
    return parts, letter
end

-- Returns true when version a sorts before version b.
function M.compare_versions(a, b)
    local pa, la = M.split_version(a)
    local pb, lb = M.split_version(b)

    local n = math.max(#pa, #pb)
    for i = 1, n do
        local xa = pa[i] or 0
        local xb = pb[i] or 0
        if xa ~= xb then
            return xa < xb
        end
    end

    return la < lb
end

-- Minimal shell quoting helper for os.execute arguments.
function M.quote(s)
    return '"' .. tostring(s):gsub('"', '\\"') .. '"'
end

return M
