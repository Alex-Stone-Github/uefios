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
        .root_source_file = b.path("src/common/com.zig"),
    });
    common_mod.addAssemblyFile(b.path("src/common/util.s"));

    const bootloader_mod = b.createModule(.{
        .root_source_file = b.path("src/bootloader/boot.zig"),
        .target = bootloader_target,
        .optimize = optimize,
    });
    bootloader_mod.addImport("com", common_mod);
    const bootloader = b.addExecutable(.{
        .name = "BOOTX64",
        .use_llvm = true,
        .root_module = bootloader_mod,
    });

    const kernel_mod = b.createModule(.{
        .root_source_file = b.path("src/kernel/bootstrap.zig"),
        .target = kernel_target,
        .optimize = optimize,
        .code_model = .kernel,
    });
    kernel_mod.addAssemblyFile(b.path("src/kernel/io.s"));
    kernel_mod.addImport("com", common_mod);
    const kernel = b.addExecutable(.{
        .name = "kernel.elf",
        .use_llvm = true,
        .root_module = kernel_mod,
    });
    kernel.setLinkerScript(b.path("src/kernel/script.ld"));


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
        //"-d", "int,cpu_reset",
        //"-no-reboot",
        "-nographic",
        "-drive",
        b.fmt("if=pflash,format=raw,readonly=on,file={s}", .{ovmf_file}),
        "-drive", "format=raw,file=fat:rw:zig-out",
    });
    run_cmd.step.dependOn(install_esp);

    const run_step = b.step("run", "Build a os image and run with qemu");
    run_step.dependOn(&run_cmd.step);
}

