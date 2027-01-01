# AI-assisted diagnostic for issue 8930. No Voice Access or microphone use.
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName UIAutomationClient,UIAutomationTypes,WindowsBase
$edge = "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe"
Write-Host ('Version ' + [Environment]::OSVersion.Version + ', Edge ' + (Get-Item $edge).VersionInfo.ProductVersion)
$condition = New-Object System.Windows.Automation.PropertyCondition(
 [System.Windows.Automation.AutomationElement]::ControlTypeProperty,
 [System.Windows.Automation.ControlType]::CheckBox)
$root = [System.Windows.Automation.AutomationElement]::RootElement
$children = [System.Windows.Automation.TreeScope]::Children
$desc = [System.Windows.Automation.TreeScope]::Descendants
function Measure-Boxes([string] $phase) {
  Set-Content -Path 'phase.txt' -Value $phase -Encoding ascii
  for ($attempt=0; $attempt -lt 25; $attempt++) {
    Start-Sleep -Seconds 1
    $windows = $root.FindAll($children,[System.Windows.Automation.Condition]::TrueCondition)
    $top = $windows | Where-Object { $_.Current.Name -like "*8930-$phase*" } | Select-Object -First 1
    if ($null -ne $top) {
      $boxes = $top.FindAll($desc,$condition)
      if ($boxes.Count -gt 0) {break}
    }
  }
  if ($null -eq $top -or $boxes.Count -eq 0) {
    $windows | ForEach-Object {Write-Host $_.Current.ClassName ($_.Current.Name -match '8930') }
    if (Test-Path results.log) {Get-Content results.log}
    throw 'No matching UIA checkboxes in the app window'
  }
  foreach ($box in $boxes) {
    $c=$box.Current
    $pt=New-Object System.Windows.Point
    $clickable='unknown'
    try { $clickable=$box.TryGetClickablePoint([ref]$pt) } catch { Write-Host $_.Exception.Message }
    $toggle=$null
    $hasToggle=$box.TryGetCurrentPattern([System.Windows.Automation.TogglePattern]::Pattern,[ref]$toggle)
    $record=[ordered]@{phase=$phase;name=$c.Name;enabled=$c.IsEnabled;focusable=$c.IsKeyboardFocusable;
       toggle=$hasToggle;offscreen=$c.IsOffscreen;bounds=$c.BoundingRectangle.ToString();
       clickable=$clickable;point=$pt.ToString();provider=$c.FrameworkId}
    Write-Host ('UIA ' + ($record | ConvertTo-Json -Compress))
  }
}
Set-Content -Path 'phase.txt' -Value 'stock' -Encoding ascii
$web=Start-Process node.exe -ArgumentList 'server.cjs' -PassThru -NoNewWindow
try {
  Start-Sleep -Seconds 1
  $browser=Start-Process $edge -ArgumentList @('--no-first-run','--no-default-browser-check','--disable-gpu','--disable-background-networking','--force-renderer-accessibility','--enable-features=UiaProvider','--window-position=0,0','--window-size=1100,700',"--user-data-dir=$env:RUNNER_TEMP\test8930",'--app=http://127.0.0.1:8329/index.html') -PassThru
  Measure-Boxes 'stock'
  Measure-Boxes 'before'
  Measure-Boxes 'after'
  Get-Content results.log
} finally {
  if ($browser -and !$browser.HasExited) {$null=$browser.CloseMainWindow()}
  if (!$web.HasExited) {$web.Kill()}
}
