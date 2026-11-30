{
  buildGoModule,
  lib,
  pins,
}:
buildGoModule (finalAttrs: {
  pname = "jj-patch-edit";
  version = "0-unstable-2025-11-18";
  src = pins.jj-patch-edit;

  __structuredAttrs = true;

  vendorHash = null;
  ldflags = [ "-s" ];

  meta = {
    description = "Diff tool for jujitsu";
    homepage = "https://github.com/aslatter/jj-patch-edit";
    license = lib.licenses.mit;
    maintainers = with lib.maintainers; [ ];
    mainProgram = "jj-patch-edit";
  };
})
