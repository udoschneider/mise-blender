local http = require("http")
local util = require("util")

local LTS = {
    ["2.83"] = true,
    ["2.93"] = true,
    ["3.3"] = true,
    ["3.6"] = true,
    ["4.2"] = true,
}

function PLUGIN:Available(ctx)
    local resp, err = http.get({ url = util.release_base })
    if err ~= nil then
        error("Failed to fetch Blender releases: " .. err)
    end
    if resp.status_code ~= 200 then
        error("Failed to fetch Blender releases: HTTP " .. resp.status_code)
    end

    local seen = {}
    local versions = {}

    local function add(version, note)
        if not seen[version] then
            seen[version] = true
            table.insert(versions, { version = version, note = note })
        end
    end

    -- Iterate over every BlenderX.Y/ release directory. Only 2.83+ (the LTS
    -- era where release archives ship a <version>.sha256 file) is supported
    -- for installation, so skip anything older.
    for major, minor in resp.body:gmatch('href="Blender(%d+)%.(%d+)/"') do
        local mj = tonumber(major)
        local mn = tonumber(minor)
        if mj > 2 or (mj == 2 and mn >= 83) then
            local base = major .. "." .. minor
            local note = LTS[base] and "LTS" or nil
            local listing, lerr = http.get({ url = util.release_base .. "Blender" .. base .. "/" })

            if lerr == nil and listing.status_code == 200 then
                for fname in listing.body:gmatch('href="blender%-([^"]+)"') do
                    if
                        fname:match("%.tar%.xz$")
                        or fname:match("%.tar%.bz2$")
                        or fname:match("%.zip$")
                        or fname:match("%.dmg$")
                    then
                        local v = fname:match("^([^%-]+)")
                        if v and not v:match("[Aa]lpha") and not v:match("[Bb]eta") and not v:match("rc") then
                            add(v, note)
                        end
                    end
                end
            end
        end
    end

    -- vfox convention: return newest-first; mise handles ordering for display.
    table.sort(versions, function(a, b)
        return util.compare_versions(b.version, a.version)
    end)

    return versions
end
