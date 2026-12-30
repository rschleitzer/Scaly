# Scaly installer for Windows -- https://scaly.io
#
#   irm https://scaly.io/install.ps1 | iex
#
# Installs Scaly into %USERPROFILE%\.scaly with NO administrator rights --
# three programs:
#   scaly     the tool: `scaly run`, `scaly build`, `scaly test`; alone, the REPL
#   scalyc    the compiler, with a C compiler's command line (-o -c -S -O2)
#   scalyls   the language server the VS Code extension starts
# and beside them the standard library and the standard packages as sources.
#
# The programs are downloaded ready to run for Windows 10 and newer, x64 and
# arm64, and load nothing but what Windows brings. `scaly run`, `scaly test`
# and the REPL need nothing else. `scaly build` LINKS a program, and for that
# it needs the Visual Studio Build Tools (the "Desktop development with C++"
# workload: the linker, the C runtime's libraries, a Windows SDK) -- as Rust
# does on this target. Nothing else: no LLVM, no clang, no developer prompt;
# the compiler finds the Build Tools itself. Where they are missing this
# script says so and FETCHES them (winget, or Microsoft's bootstrapper where
# there is no winget); Windows asks once for administrator rights.
#
# Before anything is fetched, the script shows Scaly's license (MIT) and asks
# whether you accept it; nothing is installed without. Where nobody can
# answer, SCALY_ACCEPT_LICENSE=1 is the acceptance.
#
# Environment overrides:
#   SCALY_ACCEPT_LICENSE  set to 1 to accept the license without being asked
#   SCALY_PREFIX          install location            (default %USERPROFILE%\.scaly)
#   SCALY_VERSION         version to fetch            (default: the newest,
#                         which <base>/downloads/latest names)
#   SCALY_INSTALL_BASE    base URL for downloads, or a local directory holding
#                         the two archives            (default https://scaly.io)
#   SCALY_UNCHECKED       set to 1 to install archives that cannot be checked
#                         against their published checksums; without it that
#                         stops the installation (a wrong sum always does)
#   SCALY_NO_MODIFY_PATH  set to 1 to leave PATH alone
#   SCALY_BUILD_TOOLS     install (default) | ask | skip -- what to do when the
#                         Build Tools are missing
#
# Layout:  %USERPROFILE%\.scaly\toolchain   libexec\ (the three programs, put
#                                           on PATH), lib\, packages\, seed\
#          %USERPROFILE%\.scaly\cache       compiled packages (made on first use)
# The programs find the packages beside themselves; no variable names the
# toolchain, and the directory can be moved (a SCALY_HOME that is set wins).
# Running the script again replaces the toolchain; a run that fails leaves the
# installed one as it was.
#
# Uninstall: remove %USERPROFILE%\.scaly and the PATH entry this script adds.
#
# *tests/install/run-windows.sh installs with this script from archives made
# of the tree and runs what the installed programs must be able to do. NOT
# tested there: the winget route (it installs several GB system-wide).
# Written for Windows PowerShell 5.1, which every Windows 10 has.

function Install-Scaly {
    $ErrorActionPreference = 'Stop'
    function Say([string]$m) { Write-Host "scaly-install: $m" }
    # *Windows renames no directory while a program has a file below it open,
    # and what was just proved may still be held: a linker can leave a helper
    # running behind it, a scanner reads what is new. So a
    # rename and a removal are tried for ten seconds before they count as failed.
    # Take-Name says why it failed, or nothing; Gone whether the directory is away.
    function Take-Name([string]$from, [string]$name) {
        for ($i = 0; ; $i++) {
            try { Rename-Item $from $name -ErrorAction Stop; return '' }
            catch {
                if ($i -ge 19) { return $_.Exception.Message }
                Start-Sleep -Milliseconds 500
            }
        }
    }
    function Gone([string]$d) {
        for ($i = 0; $i -lt 20; $i++) {
            if (-not (Test-Path $d)) { return $true }
            try { Remove-Item -Recurse -Force $d -ErrorAction Stop } catch { Start-Sleep -Milliseconds 500 }
        }
        return (-not (Test-Path $d))
    }

    # ---- the license, before anything is fetched or changed: it is shown,
    # and nothing is installed unless it is accepted -- at the prompt, or,
    # where there is no one to ask (CI, -NonInteractive), by
    # SCALY_ACCEPT_LICENSE=1. The text is LICENSE's, word for word
    # (tools/publish-install.sh checks it).
    $licenseText = @'
The MIT License (MIT)

Copyright (c) 2016-2026 Ralf Schleitzer

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
'@
    $licenseBase = if ($env:SCALY_INSTALL_BASE -and -not (Test-Path $env:SCALY_INSTALL_BASE -PathType Container)) { $env:SCALY_INSTALL_BASE } else { 'https://scaly.io' }
    Write-Host ""
    Write-Host "Scaly is distributed under this license:"
    Write-Host ""
    foreach ($line in ($licenseText -split "`r?`n")) { Write-Host "    $line" }
    Write-Host ""
    Write-Host "The programs also contain third-party software under its own licenses:"
    Write-Host "$licenseBase/downloads/THIRD-PARTY-LICENSES.txt"
    Write-Host "Both files are installed with Scaly (LICENSE, THIRD-PARTY-LICENSES.txt)."
    Write-Host ""
    if ($env:SCALY_ACCEPT_LICENSE -eq '1') {
        Say "the license is accepted (SCALY_ACCEPT_LICENSE=1)"
    } else {
        $answer = $null
        try { $answer = Read-Host 'Do you accept the license? [y/N]' } catch { $answer = $null }
        if ($null -eq $answer) {
            Say "error: the license must be accepted before Scaly is installed, and there is no one to ask. To accept it, set SCALY_ACCEPT_LICENSE=1:  `$env:SCALY_ACCEPT_LICENSE = '1'; irm $licenseBase/install.ps1 | iex"
            return
        }
        if ($answer.Trim() -notmatch '^(y|yes)$') {
            Say "the license was not accepted; nothing was installed. (Where nobody can answer, SCALY_ACCEPT_LICENSE=1 accepts it.)"
            return
        }
        Say "the license is accepted"
    }

    $prefix =if ($env:SCALY_PREFIX) { $env:SCALY_PREFIX } else { Join-Path $env:USERPROFILE '.scaly' }
    $base = if ($env:SCALY_INSTALL_BASE) { $env:SCALY_INSTALL_BASE } else { 'https://scaly.io' }
    # The version: the one asked for, else the newest published -- a version's
    # archives do not change once they are out, so the default must move.
    $version = $env:SCALY_VERSION
    if (-not $version) {
        if (Test-Path $base -PathType Container) {
            $latest = Join-Path $base 'latest'
            if (Test-Path $latest) { $version = (Get-Content $latest -Raw).Trim() }
        } else {
            [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
            # Content is text only where the answer says that it is text; of
            # another type Windows PowerShell hands over the bytes, and as
            # text those are their numbers
            try {
                $said = (Invoke-WebRequest -UseBasicParsing "$base/downloads/latest").Content
                if ($said -is [byte[]]) { $said = [System.Text.Encoding]::UTF8.GetString($said) }
                $version = "$said".Trim()
            } catch { $version = $null }
        }
        # ... and a page that some network puts in front of the site names none
        if ($version -notmatch '^[0-9]+(\.[0-9]+)+$') { Say "error: cannot read which version is the newest ($base ... latest) - set SCALY_VERSION to the version wanted"; return }
    }
    $toolsMode = if ($env:SCALY_BUILD_TOOLS) { $env:SCALY_BUILD_TOOLS } else { 'install' }

    # The machine's architecture, not this PowerShell's: an x64 PowerShell on
    # an arm64 Windows reports AMD64 for itself.
    $machine = $env:PROCESSOR_ARCHITECTURE
    if ($env:PROCESSOR_ARCHITEW6432) { $machine = $env:PROCESSOR_ARCHITEW6432 }
    # ... and neither variable says it for an emulated x64 process (nor does
    # RuntimeInformation.OSArchitecture in Windows PowerShell 5.1): the
    # machine's own value is in the registry.
    try {
        $native = (Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Environment').PROCESSOR_ARCHITECTURE
        if ($native) { $machine = $native }
    } catch { }
    if ($machine -eq 'ARM64') { $arch = 'arm64'; $vcArch = 'arm64'; $vcComponent = 'Microsoft.VisualStudio.Component.VC.Tools.ARM64' }
    elseif ($machine -eq 'AMD64') { $arch = 'x86_64'; $vcArch = 'x64'; $vcComponent = 'Microsoft.VisualStudio.Component.VC.Tools.x86.x64' }
    else { Say "error: Scaly is handed out for x64 and arm64 Windows; this is $machine"; return }

    $tar = Join-Path $env:SystemRoot 'System32\tar.exe'
    if (-not (Test-Path $tar)) { Say "error: no $tar -- Windows 10 1803 or newer is needed"; return }

    $work = Join-Path ([System.IO.Path]::GetTempPath()) ("scaly-install-" + [System.Guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Force $work | Out-Null
    $new = Join-Path $prefix 'toolchain.new'
    $toolchain = Join-Path $prefix 'toolchain'
    $old = Join-Path $prefix 'toolchain.old'
    $ok = $false
    $savedHome = $env:SCALY_HOME
    $savedCache = $env:SCALY_CACHE
    try {
        # ---- the two archives: the packages and the seed, the programs
        $archives = @("scaly-$version.tar.gz", "scaly-$version-windows-$arch.zip")
        foreach ($a in $archives) {
            $dest = Join-Path $work $a
            if (Test-Path $base -PathType Container) {
                $src = Join-Path $base $a
                if (-not (Test-Path $src)) { Say "error: no $src"; return }
                Copy-Item $src $dest
            } else {
                $url = "$base/downloads/$a"
                Say "fetching $url"
                [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
                $ProgressPreference = 'SilentlyContinue'
                try { Invoke-WebRequest -UseBasicParsing -Uri $url -OutFile $dest }
                catch {
                    if ($env:SCALY_VERSION) { Say "error: Scaly $version is not available at $base (versions before 0.2.29 are no longer offered) - leave SCALY_VERSION unset to install the newest"; return }
                    Say "error: could not fetch $url ($($_.Exception.Message))"; return
                }
            }
        }

        # ---- the checksums published beside the archives: each archive
        # against its line before it is unpacked. Whatever keeps an archive
        # from being checked -- the list cannot be fetched, or is not one, or
        # has no line for the archive -- STOPS the installation: a check that
        # whoever sits on the line can switch off by withholding one file
        # checks nothing. SCALY_UNCHECKED=1 is the one way round it, and says
        # so in the output; a sum that is WRONG stops even then. Every version
        # that was published has its list, so none needs it.
        $unchecked = $env:SCALY_UNCHECKED -eq '1'
        $sumsName = "SHA256SUMS-$version"
        $sums = Join-Path $work 'SHA256SUMS'
        $lines = @()
        $missing = $null
        if (Test-Path $base -PathType Container) {
            $src = Join-Path $base $sumsName
            if (Test-Path $src) { Copy-Item $src $sums } else { $missing = "there is no $src, the checksums of Scaly $version" }
        } else {
            $src = "$base/downloads/$sumsName"
            try { Invoke-WebRequest -UseBasicParsing -Uri $src -OutFile $sums }
            catch { $missing = "could not fetch $src, the checksums of Scaly $version ($($_.Exception.Message))" }
        }
        if (-not $missing) {
            # a list has lines of a sum and a name and nothing else; an empty
            # answer or the page some network puts in front of the site is none
            $lines = @(Get-Content $sums -ErrorAction SilentlyContinue | Where-Object { "$_".Trim() } | ForEach-Object { "$_".Trim() })
            if ($lines.Count -eq 0 -or @($lines | Where-Object { $_ -notmatch '^[0-9A-Fa-f]{64}\s+\S+$' }).Count -gt 0) {
                $lines = @()
                $missing = "what came from $src is not a list of checksums"
            }
        }
        foreach ($a in $archives) {
            $why = $missing
            $want = $null
            if (-not $why) {
                foreach ($l in $lines) {
                    $f = $l -split '\s+'
                    if ($f[1] -eq $a) { $want = $f[0].ToLower() }
                }
                if (-not $want) { $why = "$a is not listed in $sumsName" }
            }
            if ($why) {
                if (-not $unchecked) {
                    Say "error: $why. What was downloaded cannot be checked, so nothing was installed. To install it unchecked all the same, set SCALY_UNCHECKED=1:  `$env:SCALY_UNCHECKED = '1'; irm $licenseBase/install.ps1 | iex"
                    return
                }
                Say "WARNING: ${why}: $a is not checked (SCALY_UNCHECKED=1)"
                continue
            }
            $got = (Get-FileHash -Algorithm SHA256 (Join-Path $work $a)).Hash.ToLower()
            if ($got -ne $want) { Say "error: checksum mismatch for $a - the download is damaged or not the one published"; return }
        }

        New-Item -ItemType Directory -Force $prefix | Out-Null
        if (-not (Gone $new)) { Say "error: $new, left by an earlier run, is held open by another program; run this again when that has ended"; return }
        New-Item -ItemType Directory -Force $new | Out-Null
        foreach ($a in $archives) {
            & $tar -x -f (Join-Path $work $a) -C $new | Out-Host
            if ($LASTEXITCODE -ne 0) { Say "error: $a did not unpack"; return }
        }
        $libexec = Join-Path $new 'libexec'
        foreach ($p in 'scalyc', 'scaly', 'scalyls') {
            if (-not (Test-Path (Join-Path $libexec "$p.exe"))) { Say "error: the archive holds no $p.exe"; return }
        }

        # ---- the programs run here: a program through the in-process JIT
        # no SCALY_HOME: the programs are to find the toolchain they lie in
        $env:SCALY_HOME = $null
        $env:SCALY_CACHE = Join-Path $work 'cache'
        $hello = Join-Path $work 'hello.scaly'
        [System.IO.File]::WriteAllText($hello, "print(`"Hello from Scaly!`")`n")
        $ErrorActionPreference = 'Continue'
        $out = & (Join-Path $libexec 'scaly.exe') run $hello
        $rc = $LASTEXITCODE
        $ErrorActionPreference = 'Stop'
        if ($rc -ne 0 -or "$out".Trim() -ne 'Hello from Scaly!') {
            Say "error: the installed tool does not run a program (rc $rc, '$out')"
            return
        }
        Say "scaly run: ok"

        # ---- the Build Tools: what `scaly build` links with
        $pf86 = ${env:ProgramFiles(x86)}
        $haveTools = {
            $vswhere = Join-Path $pf86 'Microsoft Visual Studio\Installer\vswhere.exe'
            if (-not (Test-Path $vswhere)) { return }
            $found = $false
            foreach ($vs in @(& $vswhere -utf8 -products * -property installationPath)) {
                if ($vs -and (Test-Path (Join-Path $vs "VC\Tools\MSVC\*\lib\$vcArch\libcmt.lib"))) { $found = $true }
            }
            $sdkRoot = if ($env:WindowsSdkDir) { $env:WindowsSdkDir } else { Join-Path $pf86 'Windows Kits\10' }
            $found -and (Test-Path (Join-Path $sdkRoot "Lib\*\um\$vcArch\kernel32.lib"))
        }
        $tools = & $haveTools
        if (-not $tools -and $toolsMode -ne 'skip') {
            Say "the Visual Studio Build Tools (C++ tools for $vcArch and a Windows SDK) are not installed."
            Say "scaly run, scaly test and the REPL work without them; scaly build needs them to link."
            $winget = Get-Command winget -ErrorAction SilentlyContinue
            $components = "--add Microsoft.VisualStudio.Workload.VCTools --includeRecommended --add $vcComponent"
            $line = "winget install --id Microsoft.VisualStudio.BuildTools -e --source winget --override `"--passive --wait $components`""
            # ★Visual Studio 2026 (18.x), the toolset the archives are BUILT with:
            # objects link with the same toolset or a newer one, never an older.
            # The id named 2022 until 2026-10-04 -- written from memory.
            # They are FETCHED unless told otherwise (2026-10-04): the newcomer's
            # first `scaly build` is to work, and all it asks of him is Windows'
            # one question for administrator rights.
            $fetch = $true
            if ($toolsMode -eq 'ask') {
                $fetch = $false
                if ([Environment]::UserInteractive -and -not [Console]::IsInputRedirected) {
                    $answer = Read-Host "scaly-install: fetch them now (several GB, asks for administrator rights)? [Y/n]"
                    $fetch = $answer -notmatch '^[nN]'
                }
            }
            if ($fetch) {
                Say "fetching them now -- Microsoft's installer, several GB, under Microsoft's license terms"
                Say "(https://visualstudio.microsoft.com/license-terms/); Windows asks once for administrator rights."
                Say "SCALY_BUILD_TOOLS=skip leaves them out."
                $ErrorActionPreference = 'Continue'
                # a remote shell has no desktop to show the progress on
                $shown = if ($env:SSH_CONNECTION -or -not [Environment]::UserInteractive) { '--quiet' } else { '--passive' }
                if ($winget) {
                    # ★`--source winget`: without it winget asks every source it
                    # knows, and one that fails ends the command -- on a fresh
                    # Windows 11 (2026-10-05, at the screen) the Store source
                    # answered "0x8a15005e: the server certificate did not match"
                    # and winget then refused to choose, the package found
                    # under `winget` in the same breath.
                    # winget writes UTF-8 and, into a pipe, one line per step of
                    # its spinner and its progress bar: read as the console's
                    # code page that was a screen of garbled letters (seen 2026-10-05).
                    # So it is read as UTF-8, and the spinner and the bars are
                    # left out -- what it SAYS stays.
                    $savedEncoding = [Console]::OutputEncoding
                    try {
                        [Console]::OutputEncoding = [System.Text.Encoding]::UTF8
                        & winget install --id Microsoft.VisualStudio.BuildTools -e --source winget --accept-source-agreements --accept-package-agreements --override "$shown --wait $components" |
                            Where-Object { $_ -notmatch '^\s*[-\\|/]?\s*$' -and $_ -notmatch '[\u2580-\u259F]' } | Out-Host
                    } finally {
                        [Console]::OutputEncoding = $savedEncoding
                    }
                    $tools = & $haveTools
                    if (-not $tools) { Say "winget did not install them; taking Microsoft's installer directly" }
                }
                if (-not $tools) {
                    # no winget -- an older Windows, an account that never signed
                    # in at the screen -- or a winget that failed: Microsoft's
                    # bootstrapper itself
                    $boot = Join-Path $work 'vs_BuildTools.exe'
                    try {
                        $savedProgress = $ProgressPreference
                        $ProgressPreference = 'SilentlyContinue'
                        Invoke-WebRequest -UseBasicParsing 'https://aka.ms/vs/stable/vs_BuildTools.exe' -OutFile $boot
                        $ProgressPreference = $savedProgress
                        $admin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
                        $bootArgs = "$shown --wait --norestart $components"
                        if ($admin) { Start-Process -FilePath $boot -ArgumentList $bootArgs -Wait }
                        else { Start-Process -FilePath $boot -ArgumentList $bootArgs -Wait -Verb RunAs }
                    } catch {
                        Say "the Build Tools' installer did not run: $($_.Exception.Message)"
                    }
                }
                $ErrorActionPreference = 'Stop'
                $tools = & $haveTools
                if (-not $tools) {
                    Say "the Build Tools are still not found; scaly build will say so when it is asked to link"
                    Say "to install them later:  $line"
                } else {
                    # Microsoft's installer may end with "Restart your PC to
                    # finish installation" -- seen 2026-10-04 on a fresh Windows
                    # 11; the build below ran without one.
                    Say "the Build Tools are installed. If Microsoft's installer asked for a restart above:"
                    Say "Scaly does not need one -- the check below builds a program right now."
                }
            } else {
                Say "to install them later:  $line"
                Say "(or the Visual Studio Installer: workload `"Desktop development with C++`")"
            }
        }
        if ($tools) {
            $exe = Join-Path $work 'hello.exe'
            $ErrorActionPreference = 'Continue'
            & (Join-Path $libexec 'scaly.exe') build $hello -o $exe | Out-Host
            $rc = $LASTEXITCODE
            $out = if ($rc -eq 0) { & $exe } else { '' }
            $ErrorActionPreference = 'Stop'
            if ($rc -ne 0 -or "$out".Trim() -ne 'Hello from Scaly!') {
                Say "error: the installed tool does not build a program (rc $rc, '$out')"
                return
            }
            Say "scaly build: ok"
        }

        # ---- into place: only now is the installed toolchain touched
        if (Test-Path $toolchain) {
            if (-not (Gone $old)) { Say "error: $old, left by an earlier run, is held open by another program; run this again when that has ended"; return }
            $why = Take-Name $toolchain 'toolchain.old'
            if ($why) {
                Say "error: the installed toolchain is in use ($why)"
                Say "It is as it was. Close what runs from it -- an editor with Scaly's language server, a REPL -- and run this again."
                return
            }
        }
        $why = Take-Name $new 'toolchain'
        if ($why) {
            # held longer than that: what is open can still be read
            Say "toolchain.new is held open by another program ($why); copying it into place"
            try { Copy-Item -Recurse $new $toolchain -ErrorAction Stop }
            catch {
                Say "error: the new toolchain could not be put into place: $($_.Exception.Message)"
                Gone $toolchain | Out-Null
                return
            }
        }
        foreach ($d in @($old, $new)) {
            if (-not (Gone $d)) { Say "$d is still held open by another program; the next installation removes it, or you do" }
        }
        $bin = Join-Path $toolchain 'libexec'
        # where `scaly install` puts the programs it builds (tool.install_bin):
        # beside the toolchain, not in it -- the toolchain is replaced by the
        # next install, what the user installed is not. Until 2026-10-07 this
        # script knew nothing of it, and such a program was built into a
        # directory no PATH named.
        $userBin = Join-Path $prefix 'bin'
        if (-not (Test-Path $userBin)) { New-Item -ItemType Directory -Force -Path $userBin | Out-Null }

        if ($env:SCALY_NO_MODIFY_PATH -eq '1') {
            Say "installed into $toolchain"
            Say "PATH left alone: put $bin and $userBin on it"
        } else {
            $userPath = [Environment]::GetEnvironmentVariable('Path', 'User')
            if (-not $userPath) { $userPath = '' }
            foreach ($d in @($bin, $userBin)) {
                if (($userPath -split ';') -notcontains $d) { $userPath = ($userPath.TrimEnd(';') + ';' + $d).TrimStart(';') }
                # this session too
                if (($env:Path -split ';') -notcontains $d) { $env:Path = "$env:Path;$d" }
            }
            [Environment]::SetEnvironmentVariable('Path', $userPath, 'User')
            Say "installed into $toolchain; scaly, scalyc and scalyls are on PATH (new terminals see it),"
            Say "and so is $userBin, where scaly install puts the programs it builds"
        }
        # the same first steps install.sh prints (they were missing here until
        # 2026-10-04: two lines, and no word of how a program is built)
        Write-Host ""
        Write-Host "scaly-install: done. Scaly $version is installed in $prefix."
        Write-Host "  Try it, in a NEW terminal:"
        Write-Host "    'print(`"Hello, World!`")' | Set-Content hello.scaly"
        Write-Host "    scaly run hello.scaly                  run it"
        Write-Host "    scaly build hello.scaly -o hello.exe   build a program ..."
        Write-Host "    .\hello.exe                            ... and run that"
        Write-Host "    scaly                                  the REPL (:help, :quit)"
        Write-Host "  Uninstall:  Remove-Item -Recurse `"$prefix`"  (and remove its libexec and bin directories from PATH)"
        $ok = $true
        $script:scalyInstalled = $true
    } finally {
        $env:SCALY_HOME = $savedHome
        $env:SCALY_CACHE = $savedCache
        # a run that ended between the two renames gives the old one its name back
        if (-not (Test-Path $toolchain) -and (Test-Path $old)) { Take-Name $old 'toolchain' | Out-Null }
        if (-not $ok -and (Test-Path $new)) { Remove-Item -Recurse -Force $new -ErrorAction SilentlyContinue }
        Remove-Item -Recurse -Force $work -ErrorAction SilentlyContinue
    }
}

$script:scalyInstalled = $false
Install-Scaly
# As a file (powershell -File install.ps1) the exit code says how it went;
# piped into iex there is no file, and `exit` would close the user's terminal.
if ($MyInvocation.MyCommand.Path) {
    if ($script:scalyInstalled) { exit 0 } else { exit 1 }
}
