name: Build Kernel

on:
  workflow_dispatch:
    inputs:
      config_file:
        description: 'Config file path'
        required: true
        default: 'config.env'
        type: string
      ksu_variant:
        description: 'KernelSU variant'
        required: false
        default: 'kernelsu-next'
        type: string
      ksu_ref:
        description: 'KernelSU branch or tag'
        required: false
        default: 'legacy'
        type: string
      dry_run:
        description: 'Dry run (prepare only)'
        required: false
        default: false
        type: boolean

jobs:
  build:
    name: Build ${{ inputs.config_file }}
    runs-on: ubuntu-22.04
    steps:
      - name: Checkout repository
        uses: actions/checkout@v4

      - name: Install dependencies
        run: |
          sudo apt-get update
          sudo apt-get install -y bc bison build-essential ccache curl flex git libelf-dev libssl-dev python3 python-is-python3 tar unzip wget xz-utils zip binutils-aarch64-linux-gnu

      - name: Setup ccache
        uses: actions/cache@v4
        with:
          path: .ccache
          key: ccache-${{ inputs.config_file }}-${{ github.run_id }}
          restore-keys: |
            ccache-${{ inputs.config_file }}-

      - name: Ensure CLANG_TRIPLE and KCFLAGS
        run: |
          grep -q 'CLANG_TRIPLE=aarch64-linux-gnu-' scripts/build.sh || sed -i 's/MAKE_ARGS+=("$GCC_32")/MAKE_ARGS+=("$GCC_32")\n  MAKE_ARGS+=("CLANG_TRIPLE=aarch64-linux-gnu-")/' scripts/build.sh
          sed -i '2i export KCFLAGS=-Wno-error' scripts/build.sh

      - name: Build kernel
        env:
          CONFIG_FILE: ${{ inputs.config_file }}
          OVERRIDE_KSU_VARIANT: ${{ inputs.ksu_variant }}
          OVERRIDE_KSU_REF: ${{ inputs.ksu_ref }}
          DRY_RUN: ${{ inputs.dry_run }}
        run: |
          if [ "$DRY_RUN" = "true" ]; then
            bash scripts/build.sh prepare
          else
            bash scripts/build.sh all
          fi

      - name: Upload kernel image
        if: success() && !inputs.dry_run
        uses: actions/upload-artifact@v4
        with:
          name: Kernel-Image-fleur
          path: |
            kernel_workspace/android-kernel/out/arch/arm64/boot/Image*
            out/arch/arm64/boot/Image*
          if-no-files-found: ignore

      - name: Upload AnyKernel3
        if: success() && !inputs.dry_run
        uses: actions/upload-artifact@v4
        with:
          name: AnyKernel3-fleur
          path: |
            *.zip
            AnyKernel3/*.zip
            out/*.zip
          if-no-files-found: ignore
