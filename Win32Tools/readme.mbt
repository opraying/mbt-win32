///|
/// Header stems with no page at learn.microsoft.com/windows/win32/api/<stem>/.
/// Checked 2026-11-21. A stem not in this list gets that URL.
const NO_HEADER_PAGE : String =
  "\nafunix\namvideo\nasferr\taudevcod\nbasetsd\nbdaiface\nbdatypes\ncderr\ncertbase\nconsoleapi\nconsoleapi2\nconsoleapi3\ncorecrt\ncorecrt_wstdio\ndbgeng\ndbgprop\ndevpkey\ndevpropdef\ndlgs\ndmoreg\ndmort\ndvdevcod\ndxgitype\nedevdefs\nesent\nevcode\nexcpt\nfaultrep\nfltuserstructures\nfwpvi\ngameux\ngdiplusflat\ngdiplusgpstubs\ngdiplusmem\ngl\nhashtypes\nhidclass\nhidpi\nhidsdi\nhidusage\nhlink\nhttpext\nhttpfilt\nicu\niiscnfg\nime_cmodes\nioctltypes\nipifcons\nisguids\nkernelspecs\nknownfolders\nks\nksmedia\nksuuids\nlmcons\nlmrepl\nlmsname\nlmuseflg\nmciapi\nmediaobj\nminappmodel\nminschannel\nminwindef\nmlang\nmmiscapi2\nmprapidef\nmq\nmsxml6did\nndisport\nnserror\nntddcdrm\nntddmmc\nntddndis\nntddscsi\nntddser\nntddstor\nntddtape\nntddvol\nntstatus\nobjectheader\noffloadtypes\noidtypes\npatchapi\npciprop\npdhmsg\nplaysoundapi\npoclass\nreason\nregbag\nregstr\nsal\nsdkddkver\nshared\nshdispid\nsherrors\nsoftpub\nspapidef\nsql\nsqlext\nsqltypes\nsqlucode\nsti\nusb\nusbioctl\nusbiodef\nusbspec\nvhf\nwinapifamily\nwincon\nwincontypes\nwinpackagefamily\nwinspool\nxmllite\n"

///|
/// One-sentence description, with a documentation link when the page exists.
pub fn package_blurb(
  framework : String,
  rdl : String,
  winrt_namespace : String,
) -> String {
  if winrt_namespace != "" {
    let url = "https://learn.microsoft.com/uwp/api/\{ascii_lower(winrt_namespace)}"
    "MoonBit bindings to the WinRT namespace [\{winrt_namespace}](\{url})."
  } else {
    let stem = rdl_stem(rdl)
    let name = if stem == "" { ascii_lower(framework) } else { stem }
    if NO_HEADER_PAGE.contains("\n\{name}\n") {
      "MoonBit bindings to the Win32 `\{name}` header."
    } else {
      let url = "https://learn.microsoft.com/windows/win32/api/\{name}/"
      "MoonBit bindings to the Win32 [\{name}](\{url}) header."
    }
  }
}

///|
pub fn package_readme(name : String, blurb : String) -> String {
  "# \{name}\n\n\{blurb}\n\nPart of [win32](../README.md).\n"
}

///|
fn rdl_stem(rdl : String) -> String {
  let base = match rdl.rev_find("/") {
    Some(i) => rdl[i + 1:].to_owned()
    None => rdl
  }
  if base.has_suffix(".rdl") {
    base[:base.length() - 4].to_owned()
  } else {
    base
  }
}

///|
fn ascii_lower(s : String) -> String {
  let chars = s.to_array()
  let mut i = 0
  while i < chars.length() {
    let c = chars[i]
    if c >= 'A' && c <= 'Z' {
      chars[i] = (c.to_int() + 32).unsafe_to_char()
    }
    i = i + 1
  }
  String::from_array(chars)
}

///|
fn write_package_readme(pkg : String, cfg : TranslationConfig) -> Unit {
  let text = package_readme(pkg, package_blurb(cfg.framework, cfg.rdl, cfg.winrt_namespace))
  match write_utf8_file("\{pkg}/README.md", text) {
    Err(e) => die(e)
    Ok(_) => ()
  }
}

///|
pub fn write_package_readmes(configs : Map[String, TranslationConfig]) -> Int {
  let mut n = 0
  for pkg, cfg in configs {
    write_package_readme(pkg, cfg)
    n = n + 1
  }
  n
}
