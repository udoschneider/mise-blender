function PLUGIN:EnvKeys(ctx)
    -- The `blender` executable (or symlink, on macOS) lives at the install root.
    return {
        {
            key = "PATH",
            value = ctx.path,
        },
    }
end
