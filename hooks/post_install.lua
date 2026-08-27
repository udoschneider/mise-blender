local file = require("file")
local util = require("util")

-- On macOS Blender ships as a .dmg that mise's built-in extractor does not
-- handle, so we mount it, copy the app bundle into place and create a
-- `blender` symlink for a consistent command name across platforms.
function PLUGIN:PostInstall(ctx)
    if util.os_type() ~= "darwin" then
        return
    end

    local sdkInfo = ctx.sdkInfo[PLUGIN.name]
    local path = sdkInfo.path

    local dmgs = file.glob(file.join_path(path, "*.dmg"))
    if #dmgs == 0 then
        error("Expected a .dmg in " .. path)
    end
    local dmg = dmgs[1]

    local mount = "/tmp/mise-blender-mount-" .. tostring(os.time()) .. "-" .. tostring(math.random(1, 100000))
    os.execute("mkdir -p " .. util.quote(mount))

    local mounted = os.execute(
        "hdiutil attach " .. util.quote(dmg) .. " -nobrowse -readonly -quiet -mountpoint " .. util.quote(mount)
    )
    if mounted ~= 0 then
        os.execute("rm -rf " .. util.quote(mount))
        error("Failed to mount " .. dmg)
    end

    local app_src = mount .. "/Blender.app"
    local app_dst = path .. "/Blender.app"
    local copied = os.execute("ditto " .. util.quote(app_src) .. " " .. util.quote(app_dst))

    os.execute("hdiutil detach " .. util.quote(mount) .. " -quiet >/dev/null 2>&1")
    os.execute("rm -rf " .. util.quote(mount))
    os.remove(dmg)

    if copied ~= 0 or not file.exists(app_dst) then
        error("Failed to extract Blender.app from " .. dmg)
    end

    local bin_src = app_dst .. "/Contents/MacOS/Blender"
    if file.exists(bin_src) then
        local bin_link = path .. "/blender"
        if file.exists(bin_link) then
            os.remove(bin_link)
        end
        file.symlink(bin_src, bin_link)
    end
end
