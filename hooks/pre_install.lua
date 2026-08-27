local http = require("http")
local util = require("util")

function PLUGIN:PreInstall(ctx)
    local version = ctx.version
    local major, minor = version:match("^(%d+)%.(%d+)")
    if not major then
        error("Invalid Blender version: " .. version)
    end

    local plat = util.platform()
    local release_dir = "Blender" .. major .. "." .. minor
    local sha_url = util.release_base .. release_dir .. "/blender-" .. version .. ".sha256"

    local resp, err = http.get({ url = sha_url })
    if err ~= nil then
        error("Failed to fetch checksums for Blender " .. version .. ": " .. err)
    end
    if resp.status_code ~= 200 then
        error(
            "No download available for Blender "
                .. version
                .. " (checksum file returned HTTP "
                .. resp.status_code
                .. "). This plugin supports Blender 2.83 and later."
        )
    end

    local sha256, filename = util.find_download(resp.body, plat.candidates, plat.ext)
    if not filename then
        error(
            "Blender "
                .. version
                .. " is not available for "
                .. util.os_type()
                .. "/"
                .. util.arch()
        )
    end

    return {
        version = version,
        url = util.release_base .. release_dir .. "/" .. filename,
        sha256 = sha256,
        note = "Installing Blender " .. version,
    }
end
