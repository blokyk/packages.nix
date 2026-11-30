{ config, lib, ... }:
let
  inherit (lib) literalExpression mkOption types;

  singleOrListOf = t: with types; coercedTo t (t: [t]) (listOf t);

  matchType = types.submodule {
    options = {
      type = mkOption {
        type = types.enum [
          "string"
          "host16" "host32"
          "big16" "big32"
          "little16" "little32"
          "byte"
        ];
        default = "string";
        description = ''
          The type of the value described in `value`.
          This can be one of:
            - string
            - host16
            - host32
            - big16
            - big32
            - little16
            - little32
            - byte
        '';
      };

      offset = mkOption {
        type = types.either types.ints.unsigned (types.submodules {
          options = {
            start = mkOption { type = types.ints.unsigned; };
            end = mkOption { type = types.ints.unsigned; };
          };
        });
        example = {
          start = 0;
          end = 16;
        };
        description = ''
          The byte offset(s) in the file to check.
          This may be a single number, or an attrset with `start` and `end` attributes, indicating that all offsets in the range should be checked. The range is inclusive.
        '';
      };

      value = mkOption {
        type = types.str;
        example = literalExpression ''"\\377\\330\\377"'';
        description = ''
          The value to compare the file contents with, in the format indicated by the `type` attribute.

          Be careful to escape escape sequences so that Nix doesn't interpret them but instead they are preserved for the end DE to read.
        '';
      };

      mask = mkOption {
        type = types.nullOr types.str;
        example = "0xffffffffffffffffffffffff0000000000000000ffffffff";
      };

      AND = mkOption {
        type = types.listOf matchType;
        description = ''
          Additional matches to be done if this match succeeded.

          If any of the matches in this list succeed, it'll be considered a match;
          in other words, the elements in this list are OR'ed together;
          if you want to combine further matches with AND, you must nest them.

          For example, the following simplified expression is equivalent to `a AND (b OR (c AND d))`
          ```nix
          {
            value = a;
            AND = [
              { value = b; }
              { value = c; AND = d; }
            ];
          }
          ```

          (In accordance with the XDG spec, this is done by nesting the resulting `match` XML tags.)
        '';
      };
    };
  };

  mimeTypeType = types.submodule {
    options = {
      globs = mkOption {
        example = [
          { pattern = "*.jpg"; }
          { pattern = "*.jpeg"; }
        ];

        # we can't actually use singleOrListOf because coercedTo doesn't support submodules -_-
        type = with types; listOf (coercedTo str (pattern: { inherit pattern; }) (types.submodule {
          options = {
            pattern = mkOption {
              type = types.str;
            };

            priority = mkOption {
              type = types.ints.between 0 100;
              default = 50;
              description = ''
                Used when resolving conflicts with other glob matches: higher priorities are considered better matches than lower priorities.
                Must be an integer between 0 and 100; the default is 50.
              '';
            };

            caseSensitive = mkOption {
              type = types.bool;
              default = false;
              description = ''
                Whether the glob pattern will be matched case-sensitively or not.
              '';
            };
          };
        }));
      };

      magicPatterns = mkOption {
        type = types.listOf (types.submodule {
          options = {
            priority = mkOption {
              type = types.ints.between 0 100;
              default = 50;
              description = ''
                Used when resolving conflicts with other magic matches: higher priorities are considered better matches than lower priorities.
                Low numbers should be used for more generic types (such as 'gzip compressed data') and higher values for specific subtypes (such as a word processor format that happens to use gzip to compress the file).
                Must be an integer between 0 and 100; the default is 50.
              '';
            };

            matches = mkOption {
              type = types.nonEmptyListOf matchType;
              description = ''
                A list of possible patterns that a file should match to be this MIME type.
                These are alternative possibilities (i.e. OR matches); to combine multiple patterns, use the `AND` attribute inside an element.
              '';
            };
          };
        });
      };

      alias = mkOption {
        type = singleOrListOf types.str;
        example = [
          "image/jpeg2000"
          "image/x-jpeg2000-image"
        ];
        description = ''
          Indicate that the type is also sometimes known by other names.
        '';
      };

      subclassOf = mkOption {
        type = singleOrListOf types.str;
        example = [
          "text/html"
          "text/xml"
        ];
        description = ''
          A type is a subclass of another type if any instance of the first type is also an instance of the second.
          For example, all `image/svg` files are also `text/xml`, `text/plain` and `application/octet-stream` files.
          Subclassing is about the format, rather than the category of the data.

          Note that some file formats are also compressed files (`application/x-jar` files are also `application/zip` files).
          However, this is different to a case such as a compressed postscript file, which is not a valid postscript file itself (so `application/x-gzpostscript` does not inherit from `application/postscript`, because an application that can handle the latter may not cope with the former).

          Some types may or may not be instances of other types.
          For example, a spreadsheet file may be compressed or not.
          It is a valid spreadsheet file either way, but only inherits from `application/x-gzip` in one case.
          This information cannot be represented statically; instead an application interested in this information should run all of the magic rules, and use the list of types returned as the subclasses.
        '';
      };

      description = mkOption {
        type = types.str;
        example = "ODS spreadsheet";
        description = ''
          A human-readable textual description of the MIME type, usually composed of an acronym of the file name extension and a short description.
        '';
      };

      acronym = mkOption {
        type = types.nullOr types.str;
        example = "ODS";
        description = ''
          Give experienced users a terse idea of the document contents.
        '';
      };

      expandedAcronym = mkOption {
        type = types.nullOr types.str;
        example = "OpenDocument Spreadsheet";
        description = ''
          The expanded versions of the acronym elements.
          The purpose of these elements is to provide users a way to look up information on various MIME types or file formats in third-party resources.
        '';
      };

      icon = mkOption {
        type = types.nullOr types.str;
        description = ''
          Specify the icon to be used for this particular MIME type.

          Generally the icon used for a MIME type is created based on the MIME type name by mapping "/" characters to "-", but users can override this by setting this attribute to customize the icon for a particular MIME type.
          This element is not used in the system database, but only used in the user overridden database.
        '';
      };

      genericIcon = mkOption {
        type = types.nullOr types.str;
        example = "x-office-document";
        description = ''
          Specify the icon to use as a generic icon for this particular MIME type.

          This is used if there is no specific icon (see the `icon` option for how these are found).

          These are used for categories of similar types (like spreadsheets or archives) that can use a common icon.
          The [Icon Naming Specification] lists a set of such icon names.

          If this element is not specified then the MIME type name is used to generate the generic icon by using the top-level media type (e.g. `video` in `video/ogg`) and appending `-x-generic` (i.e. `video-x-generic` in the previous example).

          [Icon Naming Specification](https://wiki.freedesktop.org/Specifications/icon-naming-spec)
        '';
      };

      rootXML = mkOption {
        description = ''
          If a file is identified as being an XML file, these rules allow a more specific MIME type to be chosen based on the namespace and `localname` of the document element.
          If `localName` is present but empty then the document element may have any name, but the namespace must still match.
        '';
        type = types.nullOr (types.submodule {
          options = {
            namespaceURI = mkOption {
              type = types.str;
            };
            localName = mkOption {
              type = types.nullOr types.str;
            };
          };
        });
      };
    };
  };

  serializeMimeType = typeName: desc:
    let
      genXmlValue = xmlName: val:
        lib.optionalString (val != null) ''
          <${xmlName}>${val}</${xmlName}>
        '';
      genXmlAttr = xmlName: attrName: val:
        lib.optionalString (val != null) ''
          <${xmlName} ${attrName}="${val}"/>
        '';

      toStringOr = val: default: if val == null then default else toString val;
    in ''
      <mime-type type="${typeName}">
        ${genXmlValue "comment" desc.description}
        ${genXmlValue "acronym" desc.acronym}
        ${genXmlValue "expanded-acronym" desc.expandedAcronym}
        ${genXmlAttr "icon" "name" desc.icon}
        ${genXmlAttr "generic-icon" "name" desc.genericIcon}

        ${lib.concatMapStringsSep "\n" (
          subclass: ''<sub-class-of type="${subclass}"/>''
        ) desc.subclassOf}

        ${lib.concatMapStringsSep "\n" (
          subclass: ''<alias type="${subclass}"/>''
        ) desc.alias}

        ${lib.optionalString (desc.rootXML != null) ''
          <root-XML
            namespaceURI="${desc.rootXML.namespaceURI}"
            localName="${toStringOr desc.rootXML.localName ""}"
          />
        ''}

        ${
          lib.concatMapStringsSep "\n" (
            glob: ''
              <glob
                pattern="${glob.pattern}"
                weight="${toString glob.priority}"
                case-sensitive="${lib.boolToString glob.caseSensitive}"
              />
            ''
          ) desc.globs
        }

        ${
          lib.concatMapStringsSep "\n" (
            let
              renderOffset = offset:
                if lib.isInt offset then
                  toString offset
                else
                  "${offset.start}:${offset.end}";

              renderMatch = match: ''
                <match
                  type="${match.type}"
                  offset="${renderOffset match.offset}"
                  value="${match.value}"
                  ${lib.optionalString (match.mask != null) ''mask="${match.mask}"''}
                >
                  ${lib.concatMapStringsSep "\n" renderMatch match.AND}
                </match>
              '';
            in
            magic: ''
              <magic priority="${toString magic.priority}">
                ${lib.concatMapStringsSep "\n" renderMatch magic.matches}
              </magic>
            ''
          ) desc.magicPatterns
        }
      </mime-type>
    '';
in {
  options = {
    xdg.mime = {
      customTypes = mkOption {
        type = types.attrsOf mimeTypeType;
        description = ''
          Set of custom mime types that should be taken into account by the desktop environment.

          They can then be used in, e.g. `xdg.mimeApps.associations.added` or `xdg.mimeApps.defaultApplications`.
        '';
      };
    };
  };

  config = lib.mkIf (config.xdg.mime.enable) {
    xdg.dataFile."mime/packages/custom-xdg-mime-types.xml" = {
      text = ''
        <?xml version="1.0" encoding="UTF-8"?>
        <mime-info xmlns='http://www.freedesktop.org/standards/shared-mime-info'>
          ${
            lib.concatMapAttrsStringSep "\n" serializeMimeType config.xdg.mime.customTypes
          }
        </mime-info>
      '';

      onChange = ''
        run ${lib.getExe config.xdg.mime.sharedMimeInfoPackage} -n \
          "$HOME/.local/share/mime/"
      '';
    };
  };
}
