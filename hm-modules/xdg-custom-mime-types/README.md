# `xdg-custom-mime-types`

A small home-manager module for easily making you DE aware of custom MIME types.

Here's an example of adding a custom type for Sega CD images:

```nix
{ ... }: {
  xdg.mime = {
    enable = true;
    customTypes = {
      "application/x-sega-cd-ro" = {
        description = "Sega CD disc image";
        genericIcon = "application-x-executable";
        globs = [
            "*.sega.img"
            # give it a lower priority so it's not picked up by default
            { pattern = "*.iso"; priority = 25; }
        ];

        magicPatterns = [{
          priority = 60;
          matches = [
            # 2048-byte sectors
            {
              value = "SEGADISCSYSTEM\\040\\040";
              offset = 0;
              AND = [
                { value = "SEGA"; offset = 256; }
                { value = "\\040SEGA"; offset = 256; }
              ];
            }
            {
              value = "SEGABOOTDISC\\040\\040";
              offset = 0;
              AND = [
                { value = "SEGA"; offset = 256; }
                { value = "\\040SEGA"; offset = 256; }
              ];
            }

            # 2352-byte sectors
            {
              value = "SEGADISCSYSTEM\\040\\040";
              offset = 16;
              AND = [
                { value = "SEGA"; offset = 272; }
                { value = "\\040SEGA"; offset = 272; }
              ];
            }
            {
              value = "SEGABOOTDISC\\040\\040";
              offset = 16;
              AND = [
                { value = "SEGA"; offset = 272; }
                { value = "\\040SEGA"; offset = 272; }
              ];
            }
          ];
        }];
      };
    };
  };
}
```
