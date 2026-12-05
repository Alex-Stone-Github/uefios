const std = @import("std");

pub fn build(b: *std.Build) void {
    const optimize = b.standardOptimizeOption(.{});
    const target = b.resolveTargetQuery(.{
        .cpu_arch = .x86_64,
        .os_tag = .uefi,
    });

    const kernel_mod = b.createModule(.{
        .root_source_file = b.path("src/root.zig"),
        .target = target,
        .optimize = optimize,
    });
    kernel_mod.addAssemblyFile(b.path("src/util.s"));

    const kernel = b.addExecutable(.{
        .name = "BOOTX64",
        .root_module = kernel_mod,
        .use_llvm = true,
    });
    const install_efi = b.addInstallFile(kernel.getEmittedBin(), 
        "EFI/BOOT/BOOTX64.EFI");
    b.getInstallStep().dependOn(&install_efi.step);

    // Run Step
    const ovmf_dir = b.graph.environ_map.get("OVMFDIR").?;
    const ovmf_file = b.pathJoin(&.{ ovmf_dir, "OVMF_CODE.fd" });

    const run_cmd = b.addSystemCommand(&.{
        "qemu-system-x86_64",
        "-serial", "stdio",
        "-drive",
        b.fmt("if=pflash,format=raw,readonly=on,file={s}", .{ovmf_file}),
        "-drive", "format=raw,file=fat:rw:zig-out",
        //"-nographic",
    });
    run_cmd.step.dependOn(&install_efi.step);

    const run_step = b.step("run", "Build a os image and run with qemu");
    run_step.dependOn(&run_cmd.step);
}

