# UEFI OS

I am going to write a simple OS that useses headers from the EDK 2
project(`external` folder).

## Building

This project is written in zig and c. I am not going to provide
documentation on how to build this thing as it is not finished. It
does use nix for system package management.

## Structure

- `boot` contains start of a bootloader
- `src` contains kernel code
- `external` contains vendor code

