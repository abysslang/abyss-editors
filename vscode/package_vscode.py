import argparse
import json
import zipfile
from pathlib import Path
from xml.sax.saxutils import escape, quoteattr


def collect_files(source: Path) -> list[Path]:
    files = [
        source / "package.json",
        source / "extension.js",
        source / "language-configuration.json",
        source / "seal-language-configuration.json",
        source / "syntaxes" / "abyss.tmLanguage.json",
        source / "syntaxes" / "seal.tmLanguage.json",
    ]
    node_modules = source / "node_modules"
    if node_modules.is_dir():
        files.extend(
            path for path in node_modules.rglob("*") if path.is_file() and not path.is_symlink()
        )
    return sorted(files)


def package(source: Path, output: Path, server: str) -> None:
    manifest = json.loads((source / "package.json").read_text(encoding="utf-8"))
    name, version, publisher = (
        quoteattr(manifest[key]) for key in ("name", "version", "publisher")
    )
    engine = quoteattr(manifest["engines"]["vscode"])
    output.parent.mkdir(parents=True, exist_ok=True)
    with zipfile.ZipFile(output, "w", zipfile.ZIP_DEFLATED) as archive:
        archive.writestr(
            "extension.vsixmanifest",
            f"""<PackageManifest Version="2.0.0" xmlns="http://schemas.microsoft.com/developer/vsx-schema/2011">
  <Metadata>
    <Identity Id={name} Version={version} Publisher={publisher} Language="en-US"/>
    <DisplayName>{escape(manifest['displayName'])}</DisplayName>
    <Description>{escape(manifest['description'])}</Description>
    <Properties><Property Id="Microsoft.VisualStudio.Code.Engine" Value={engine}/></Properties>
  </Metadata>
  <Installation><InstallationTarget Id="Microsoft.VisualStudio.Code"/></Installation>
  <Dependencies/>
  <Assets><Asset Type="Microsoft.VisualStudio.Code.Manifest" Path="extension/package.json" Addressable="true"/></Assets>
</PackageManifest>""",
        )
        if server:
            archive.writestr("extension/installation.json", json.dumps({"serverPath": server}))
        files = collect_files(source)
        suffixes = {path.suffix.lower().removeprefix(".") for path in files if path.suffix}
        defaults = "".join(
            f'<Default Extension={quoteattr(suffix)} ContentType="application/octet-stream"/>'
            for suffix in sorted(suffixes | {"vsixmanifest"})
        )
        archive.writestr(
            "[Content_Types].xml",
            f'<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">{defaults}</Types>',
        )
        for path in files:
            archive.write(path, "extension/" + path.relative_to(source).as_posix())


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("source", nargs="?", default=str(Path(__file__).resolve().parent))
    parser.add_argument("--server", default="")
    parser.add_argument("--output", default="")
    args = parser.parse_args()
    source = Path(args.source).resolve()
    output = Path(args.output).resolve() if args.output else source / "abyss-lang.vsix"
    package(source, output, args.server)


if __name__ == "__main__":
    main()
