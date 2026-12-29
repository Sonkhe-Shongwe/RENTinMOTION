[CmdletBinding()]
param([Parameter(Mandatory)][string]$Application)

$ErrorActionPreference = 'Stop'
$repo = (Resolve-Path (Join-Path $PSScriptRoot '../..')).Path
$build = (Resolve-Path (Join-Path $repo 'build')).Path + [IO.Path]::DirectorySeparatorChar
$exe = (Resolve-Path -LiteralPath $Application).Path
if (!$exe.StartsWith($build, [StringComparison]::OrdinalIgnoreCase)) {
    throw 'Use a test executable from the repository build directory.'
}
Add-Type -AssemblyName UIAutomationClient, UIAutomationTypes
$start = [Diagnostics.ProcessStartInfo]::new($exe)
$start.UseShellExecute = $false
$start.ArgumentList.Add('--connected')
$start.Environment['RIM_CONNECTED_ORIGIN'] = 'http://127.0.0.1:1'
$start.Environment['QT_QUICK_BACKEND'] = 'software'
$start.Environment['QT_QPA_PLATFORM'] = 'windows'
$process = [Diagnostics.Process]::Start($start)

function Find-Control([string]$Name, [Windows.Automation.ControlType]$Type, [switch]$Protected) {
    $nameCondition = [Windows.Automation.PropertyCondition]::new(
        [Windows.Automation.AutomationElement]::NameProperty, $Name
    )
    $typeCondition = [Windows.Automation.PropertyCondition]::new(
        [Windows.Automation.AutomationElement]::ControlTypeProperty, $Type
    )
    $predicate = [Windows.Automation.AndCondition]::new($nameCondition, $typeCondition)
    $deadline = [DateTime]::UtcNow.AddSeconds(15)
    do {
        $process.Refresh()
        if ($process.HasExited) { throw 'The disposable Windows review app exited.' }
        $handle = $process.MainWindowHandle
        if ($handle -ne [IntPtr]::Zero) {
            $window = [Windows.Automation.AutomationElement]::FromHandle($handle)
            if ($Protected) {
                $elements = $window.FindAll([Windows.Automation.TreeScope]::Descendants, $typeCondition)
                foreach ($element in $elements) {
                    $label = $element.Current.LabeledBy
                    if ($element.Current.IsPassword -and ($element.Current.Name -eq $Name -or $label.Current.Name -eq $Name)) {
                        return $element
                    }
                }
            } else {
                $element = $window.FindFirst([Windows.Automation.TreeScope]::Descendants, $predicate)
                if ($element) { return $element }
            }
        }
        Start-Sleep -Milliseconds 100
    } while ([DateTime]::UtcNow -lt $deadline)
    $matching = $window.FindAll([Windows.Automation.TreeScope]::Descendants, $nameCondition)
    $types = @($matching | ForEach-Object { $_.Current.ControlType.ProgrammaticName })
    $edits = $window.FindAll([Windows.Automation.TreeScope]::Descendants, $typeCondition)
    $names = @($edits | ForEach-Object { "'$($_.Current.Name)' (protected=$($_.Current.IsPassword))" })
    throw "UI Automation could not find $Name as $($Type.ProgrammaticName). Named controls: $($types -join ', '). Same-type controls: $($names -join ', ')."
}

function Invoke-Control($Control) {
    $pattern = $Control.GetCurrentPattern([Windows.Automation.InvokePattern]::Pattern)
    $pattern.Invoke()
}

try {
    $edit = [Windows.Automation.ControlType]::Edit
    $button = [Windows.Automation.ControlType]::Button
    $email = Find-Control 'Email address' $edit
    $password = Find-Control 'Password' $edit -Protected
    if (!$email.Current.IsKeyboardFocusable -or !$password.Current.IsKeyboardFocusable -or !$password.Current.IsPassword) {
        throw 'Windows UI Automation did not expose keyboard focus or password semantics.'
    }
    $emailValue = $email.GetCurrentPattern([Windows.Automation.ValuePattern]::Pattern)
    $emailValue.SetValue('acceptance@rentinmotion.invalid')
    if ($emailValue.Current.Value -ne 'acceptance@rentinmotion.invalid') {
        throw 'The email input did not accept its value through Windows UI Automation.'
    }
    Invoke-Control (Find-Control 'Sign-in options' $button)
    $null = Find-Control 'Service address' $edit
    Invoke-Control (Find-Control 'Use existing access key' $button)
    $null = Find-Control 'Access key' $edit -Protected
    Invoke-Control (Find-Control 'Use password' $button)
    $null = Find-Control 'Password' $edit -Protected
    Write-Output 'PASS: Windows UI Automation verified email input, password accessibility and sign-in option interactions.'
} finally {
    if (!$process.HasExited -and (!$process.CloseMainWindow() -or !$process.WaitForExit(10000))) {
        Stop-Process -Id $process.Id
    }
    $process.Dispose()
}
