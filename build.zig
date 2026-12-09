const std = @import("std");

pub fn build(b: *std.Build) void {
    const optimize = b.standardOptimizeOption(.{});
    const bootloader_target = b.resolveTargetQuery(.{
        .cpu_arch = .x86_64,
        .os_tag = .uefi,
    });
    const kernel_target = b.resolveTargetQuery(.{
        .cpu_arch = .x86_64,
        .os_tag = .freestanding,
    });

    const common_mod = b.createModule(.{
        .root_source_file = b.path("src/com.zig"),
    });
    common_mod.addAssemblyFile(b.path("src/util.s"));
    const common_import = std.Build.Module.Import { 
        .name = "com", 
        .module = common_mod, 
    };

    const bootloader = b.addExecutable(.{
        .name = "BOOTX64",
        .use_llvm = true,
        .root_module = b.createModule(.{
            .root_source_file = b.path("src/root.zig"),
            .target = bootloader_target,
            .optimize = optimize,
            .imports = &.{
                common_import,
            },
        }),
    });

    const kernel = b.addExecutable(.{
        .name = "kernel.elf",
        .use_llvm = true,
        .root_module = b.createModule(.{
            .root_source_file = b.path("src/kernel.zig"),
            .target = kernel_target,
            .optimize = optimize,
            .code_model = .kernel,
            .imports = &.{
                common_import
            },
        }),
    });
    kernel.setLinkerScript(b.path("script.ld"));


    // Actually intall thi sstuff to my 'esp' dir
    const install_bootloader = b.addInstallFile(bootloader.getEmittedBin(), 
        "EFI/BOOT/BOOTX64.EFI");
    const install_kernel = b.addInstallFile(kernel.getEmittedBin(),
        "kernel.elf");
    const install_esp = b.step("esp", "Basically make the /boot dir");
    install_esp.dependOn(&install_bootloader.step);
    install_esp.dependOn(&install_kernel.step);
    b.getInstallStep().dependOn(install_esp);

    // Run Step
    const ovmf_dir = b.graph.environ_map.get("OVMFDIR").?;
    const ovmf_file = b.pathJoin(&.{ ovmf_dir, "OVMF_CODE.fd" });

    const run_cmd = b.addSystemCommand(&.{
        "qemu-system-x86_64",
        "-nographic",
        "-drive",
        b.fmt("if=pflash,format=raw,readonly=on,file={s}", .{ovmf_file}),
        "-drive", "format=raw,file=fat:rw:zig-out",
    });
    run_cmd.step.dependOn(install_esp);

    const run_step = b.step("run", "Build a os image and run with qemu");
    run_step.dependOn(&run_cmd.step);
}

