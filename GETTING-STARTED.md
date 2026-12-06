# Getting started

There are two ways to use this template:

- [Start a new add-on](#start-a-new-add-on) from the template.
- [Bring an existing add-on](#bring-an-existing-add-on) to the template's build, installer, CI and releases.

Either way, you record which version of the template you started from. Your repository doesn't share history with
the template, so that note is the only way to know later which template changes you already have.

Run the commands here in Windows PowerShell 5.1, from the top of your repository unless a step says otherwise.

## Start a new add-on

### 1. Check what you'll get

**Use this template** copies the template's `main` branch as it is at that moment, not a release. Start from the latest
release if you can: it's the version that has been built, tested and published. So first compare `main` with the
release tags:

```powershell
git ls-remote https://github.com/k4kfh/alibre-csharp-addon-boilerplate main "v*"
```

Each line is a commit hash and a name. The latest release is the highest `v` tag, which is also the newest entry on the
[Releases](https://github.com/k4kfh/alibre-csharp-addon-boilerplate/releases) page.

- If `refs/heads/main` has the same hash as the latest tag, `main` is that release. Note the tag and the hash.
- If it doesn't, `main` has changes that aren't released yet. You can wait for the next release, or start from `main`
  anyway and note its hash alone.

If a tag has a second line ending in `^{}`, that line's hash is the commit. Tags made by `scripts/publish-release.ps1`
only have one line.

### 2. Create your repository

1. On GitHub, choose **Use this template** to create your repository, then clone it.
2. Run the setup script with your add-on's details. It also creates your own GUIDs:

   ```powershell
   ./scripts/new-project.ps1 -AddOnName GearTools -FriendlyName "Gear Tools" -Repository you/gear-tools -Description "Creates gears."
   ```

   By default, your add-on uses the MIT License, and Alibre's Add-On Manager links to your repository for its source
   code. The script shows the text it will use. To change it, add `-License`, `-CopyrightText` or
   `-DescriptionDetails`, or edit `project.psd1` afterwards. Run `Get-Help ./scripts/new-project.ps1 -Detailed` for
   examples.

### 3. Record the template version

The new `README.md` ends with this line:

```text
Template: TAG (COMMIT)
```

Replace `TAG` and `COMMIT` with what you noted in step 1, using the full 40-character hash:

```text
Template: v0.1.1 (2f9178e3635d5ec01a700f49cc27a82a72e3ba5f)
```

The tag is for people to read at a glance, and the hash is exact. If you started from a `main` commit that isn't a
release, write the hash alone:

```text
Template: (2f9178e3635d5ec01a700f49cc27a82a72e3ba5f)
```

The script can't fill this in, because your repository has none of the template's tags or history.

### 4. Finish setting up

1. Review the changes with `git diff`, then commit and push. CI should pass straight away, testing the installer with a
   placeholder DLL.
2. Replace the button and window in `src/AddOn/AddOnInterface.cs` with your add-on's real functionality.
3. Follow [Setting up compiling in CI](BUILD-SYSTEM.md#setting-up-compiling-in-ci) so CI can compile the real add-on.

Until step 3 is done, CI can't compile your add-on or publish releases. After that, [RELEASING.md](RELEASING.md) walks
through publishing a release.

## Bring an existing add-on

This gets an add-on that wasn't made from the template the same CI: compiled builds on GitHub's runners, installer
tests, and releases from a version tag. You copy in the template's files, then make your project fit what the build
expects.

**A passing first push proves nothing about your project.** Until CI can compile it, CI only tests the installer with
a placeholder DLL. Build locally, as in [step 6](#6-build-locally), before you rely on CI.

### 1. Copy in the template's files

Clone the latest release next to your repository. Step 1 of [Start a new add-on](#1-check-what-youll-get) shows how to
find it. This example uses `v0.1.1`:

```powershell
$template = Join-Path $env:TEMP 'addon-template'
git clone --quiet --branch v0.1.1 https://github.com/k4kfh/alibre-csharp-addon-boilerplate $template
git -C $template rev-parse HEAD
```

The last command prints the commit hash. Note it, with the tag, for [step 7](#7-record-the-template-version).

Then, from the top of your repository:

```powershell
Copy-Item -Recurse -Force "$template\.github", "$template\scripts", "$template\installer", "$template\deploy" -Destination .
Copy-Item -Force "$template\project.psd1", "$template\BUILD-SYSTEM.md", "$template\RELEASING.md" -Destination .
Remove-Item -Recurse -Force .\scripts\new-project.ps1, .\scripts\templates
Add-Content .gitignore (Get-Content "$template\.gitignore")
Add-Content .gitattributes (Get-Content "$template\.gitattributes" | Where-Object { $_ -ne '* text=auto' })
```

The template's `* text=auto` line is left out, because in an existing repository it can change the line endings of
every file. Add it yourself if you want that.

This copies:

| What | Why |
|---|---|
| `.github/workflows/` and `.github/actions/` | CI and releases. A workflow of yours named `ci.yml` or `release.yml` is replaced. |
| `.github/dependabot.yml` | Keeps the pinned actions up to date. Optional. |
| `scripts/` | Build, verify, installer, release and SDK scripts. `scripts/placeholder/` is needed for the placeholder track. |
| `installer/` | The Inno Setup script. |
| `deploy/` | The manual install script, which goes into the portable ZIP. |
| `project.psd1` | Your add-on's details. You fill it in [step 3](#3-fill-in-projectpsd1). |
| `BUILD-SYSTEM.md`, `RELEASING.md` | How the build and releases work. |
| `.gitignore` and `.gitattributes` lines | The Alibre lines in `.gitignore` keep Alibre's files out of your repository. |

`new-project.ps1` and `scripts/templates/` are left out, because they set up a new add-on. Don't run
`new-project.ps1` on an existing add-on: it creates new GUIDs, and overwrites your `README.md`, `CHANGELOG.md` and the
copyright line in `LICENSE`.

Check `.gitignore` and `.gitattributes` for lines that are now there twice, then delete the clone:

```powershell
Remove-Item -Recurse -Force $template
```

### 2. Fit your project to the build

The build scripts name these paths directly:

| Path | What it is |
|---|---|
| `src\AddOn\AddOn.sln` | The solution `scripts/build.ps1` builds. |
| `src\AddOn\AddOn.adc` | Your `.adc` file. The build fills in its values from `project.psd1`. |
| `src\AddOn\AddOn.ico` | The add-on's icon, also used for the Setup program. |
| `src\AddOn\bin\Release\<AddOnName>.dll` | Where the build collects the compiled DLL. |

Move your project into `src\AddOn\` with those names. The project file's own name doesn't matter. If you'd rather
keep your layout, change the paths in `scripts/build.ps1` (`$addOnDir`, `AddOn.sln`, `AddOn.adc`, `AddOn.ico`) and
`SetupIconFile` in `installer/setup.iss`. Each later template change to those lines then needs the same edit.

The easiest way to meet the rest is to copy the template's `src/AddOn/AddOn.csproj` and `AddOn.sln` into
`src\AddOn\`, then:

1. Move your `.cs` files there, and list them in the project's `<Compile>` items in place of `AddOnEntry.cs` and
   `AddOnInterface.cs`. Leave out `Properties\AssemblyInfo.cs`: the build writes those attributes itself.
2. Add any other references your code needs, and set `RootNamespace` to your own.
3. Delete your old project and solution files.

To keep your own project file instead, it needs all of this:

- **An old-style (non-SDK) project** for .NET Framework 4.8. SDK-style projects aren't supported as they are: their
  output folder and generated assembly attributes differ from what the build expects.
- **x64.** The solution needs a `Release|x64` configuration, because the build passes `/p:Platform=x64`. Set
  `PlatformTarget` to `x64`, and `OutputPath` to `bin\$(Configuration)\` (not the usual `bin\x64\Release\`).
- **The build's properties.** The build passes `AddOnVersion`, `AddOnName`, `AddOnFriendlyName`, `AddOnTitle`,
  `AddOnPublisher`, `AddOnCopyright` and `AlibreSdkDir`. Copy the template project's property defaults, set
  `AssemblyName` to `$(AddOnName)`, and copy its `WriteVersionInfo` target, which stamps the version and copyright on
  the DLL.
- **No version attributes of your own.** Remove `AssemblyVersion`, `AssemblyFileVersion`,
  `AssemblyInformationalVersion`, `AssemblyTitle`, `AssemblyProduct`, `AssemblyCompany` and `AssemblyCopyright` from
  `Properties\AssemblyInfo.cs`, or the compile fails with duplicate attributes.
- **Alibre references through `$(AlibreSdkDir)`,** like the template's `AlibreX` and `AlibreAddOn` references, with
  `Private` set to `False`. If you use other Alibre files, add them to the list in `scripts/resolve-sdk.ps1`.
- **Alibre's entry points.** `scripts/verify-binary.ps1` checks for a public class `AlibreAddOnAssembly.AlibreAddOn`
  with public static `AddOnLoad`, `AddOnInvoke`, `AddOnUnload` and `GetAddOnInterface` methods.

The `.adc` file needs the same elements as the template's `src/AddOn/AddOn.adc`: `Author`, `DLL`, `Icon`, `Menu`,
`Copyright`, `Description`, and a `Property` named `Identifier`. The build fills those in and keeps everything else.

These aren't supported without changes to the scripts:

- **More files than the DLL, `.adc` and `.ico`,** such as other DLLs. The build stages only those three files,
  `verify-binary.ps1` fails on anything else, and the installer installs only those. To ship more, change
  `scripts/build.ps1`, the `$expected` list in `scripts/verify-binary.ps1`, `[Files]` in `installer/setup.iss`, and
  the file list in `scripts/test-installer.ps1`.
- **NuGet packages.** The build doesn't restore packages, and a package's DLLs wouldn't be installed.

### 3. Fill in `project.psd1`

Fill it in by hand. A published add-on must keep its identifier: a new one makes Alibre treat it as a different
add-on, installed beside the old one.

| Key | Value |
|---|---|
| `AddOnName` | Your DLL's file name without `.dll`, in letters and digits. It also names the install folder and the Setup program. |
| `FriendlyName` | The `friendlyName` in your `.adc`. |
| `Title` | The name in Windows' Installed apps list. |
| `Description` | The first line of your `.adc` description. The build adds the version line after it. |
| `DescriptionDetails` | The rest of your description's lines, or `@()`. |
| `Publisher`, `Copyright` | Your name, and your copyright notice. `LICENSE` must contain the `Copyright` text exactly. |
| `CopyrightText` | The Copyright field in Alibre's Add-On Manager. It must include `Copyright`. |
| `SourceUrl`, `ReportProblemUrl`, `ReleasesUrl` | Your repository's links. |
| `Identifier` | The `Identifier` value from your existing `.adc`, unchanged. |
| `InstallerAppId` | See [step 4](#4-plan-the-installer-change). |
| `SdkCommit`, `SdkFolder` | Set `SdkCommit` to `''` for now. You set both in [step 5](#5-set-up-compiling-in-ci). |

`Identifier` and `InstallerAppId` must be GUIDs in braces, such as `{46C80F03-8F3F-41B3-9615-9DF167D2C195}`. If your
`.adc` has its `Identifier` without braces, keeping it needs changes to the GUID check in `scripts/verify-binary.ps1`
and the registry value name in `installer/setup.iss`. To make a new GUID:

```powershell
'{' + [guid]::NewGuid().ToString().ToUpperInvariant() + '}'
```

Your repository also needs:

- **`LICENSE`,** containing the `Copyright` text. The Setup program shows it, and it goes into the install folder and
  the portable ZIP.
- **`CHANGELOG.md`** with a `## [x.y.z]` heading for each release, as in [RELEASING.md](RELEASING.md). A release
  stops if its version has no section.

### 4. Plan the installer change

The template's Setup program installs to `%ProgramData%\Alibre AddOns\<AddOnName>`, and registers the add-on under
`HKEY_LOCAL_MACHINE\SOFTWARE\Alibre Design Add-Ons` with a value named after `Identifier`. Uninstalling removes that
value and the whole install folder.

If you never had an installer, set `InstallerAppId` to a new GUID.

If you had one, the template's Setup program can't remove it. Both install the add-on under the same `Identifier`,
and uninstalling the old one later deletes the registry value the new one needs. So set `InstallerAppId` to a new
GUID, and tell people in your first release's notes to uninstall the old version before installing this one.

If your old installer was made with Inno Setup and its `AppId` is a GUID, you can set `InstallerAppId` to that `AppId`
instead, so the new Setup program upgrades the old installation in place. Write it with single braces, such as
`{46C80F03-8F3F-41B3-9615-9DF167D2C195}`, even though the `.iss` file writes it as `{{46C80F03-...}`. Inno Setup then installs into the old
folder rather than `%ProgramData%\Alibre AddOns\<AddOnName>`, and uninstalling deletes that whole folder. Test the
upgrade from your last release by hand: `scripts/test-installer.ps1` only tests upgrades between versions built by
this template.

### 5. Set up compiling in CI

Follow [Setting up compiling in CI](BUILD-SYSTEM.md#setting-up-compiling-in-ci): the private repository for Alibre's
files, `SdkCommit` and `SdkFolder` in `project.psd1`, the deploy key, and the two repository secrets.

### 6. Build locally

You need Visual Studio with .NET desktop development, .NET Framework 4.8, and Alibre Design installed:

```powershell
./scripts/build.ps1 -Version 0.0.0
./scripts/verify-binary.ps1 -Version 0.0.0
```

`verify-binary.ps1` names anything that doesn't match `project.psd1`. When both pass, commit and push, and check that
CI's **Compile Add-On** and **Installer Test** jobs pass. Then release a pre-release first, following
[RELEASING.md](RELEASING.md), and install it in Alibre by hand.

### 7. Record the template version

Add a line to your `README.md` with the tag and hash you noted in [step 1](#1-copy-in-the-templates-files):

```text
Template: v0.1.1 (2f9178e3635d5ec01a700f49cc27a82a72e3ba5f)
```

## Taking template updates

You can't merge template changes, because your repository doesn't share history with the template. Make them by hand
instead:

1. Find the template's newer version, as in step 1 of [Start a new add-on](#1-check-what-youll-get).
2. Compare your recorded version with it on GitHub, using tags or full hashes:

   ```text
   https://github.com/k4kfh/alibre-csharp-addon-boilerplate/compare/v0.1.0...v0.1.1
   ```

   The template's [CHANGELOG.md](https://github.com/k4kfh/alibre-csharp-addon-boilerplate/blob/main/CHANGELOG.md) says
   what each release changed and why.
3. Make the same changes in your repository. Keep your own values: `project.psd1`, `README.md`, `CHANGELOG.md`,
   `LICENSE`, and your add-on's code. If you changed a template file, such as paths in `scripts/build.ps1`, keep
   your change too.
4. Build and verify as in [step 6](#6-build-locally), and push.
5. Update the `Template:` line in your `README.md` to the new tag and hash.
