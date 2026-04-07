$configFile = "C:\scripts\config.txt"
if (Test-Path $configFile) {
    $printerName = (Get-Content $configFile -Raw).Trim().Replace("`0", "")
} else {
    $printerName = "MP-4200 TH"
}

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

$tempoOriginal = 15
$ultimoJobId = 0 # Variável para travar repetições do mesmo documento

while ($true) {
    try {
        $job = Get-PrintJob -PrinterName $printerName -ErrorAction SilentlyContinue | Select-Object -First 1
        
        # SÓ ENTRA SE TIVER JOB E SE O ID FOR DIFERENTE DO ÚLTIMO QUE PROCESSAMOS
        if ($job -and $job.ID -ne $ultimoJobId) {
            
            $form = New-Object System.Windows.Forms.Form
            $form.Text = "Confirmação de Impressão"
            $form.Size = New-Object System.Drawing.Size(350,180)
            $form.StartPosition = "CenterScreen"
            $form.TopMost = $true
            $form.FormBorderStyle = "FixedDialog"
            $form.ControlBox = $false 

            $label = New-Object System.Windows.Forms.Label
            $label.Text = "Imprimindo: $($job.DocumentName)`n`nImprimir automaticamente em: $tempoOriginal segundos"
            $label.Location = New-Object System.Drawing.Point(20,20)
            $label.Size = New-Object System.Drawing.Size(300,60)
            $label.TextAlign = "MiddleCenter"
            $form.Controls.Add($label)

            $btnSim = New-Object System.Windows.Forms.Button
            $btnSim.Text = "Sim (Enter)"
            $btnSim.Location = New-Object System.Drawing.Point(50,100)
            $btnSim.DialogResult = "Yes"
            $form.Controls.Add($btnSim)

            $btnNao = New-Object System.Windows.Forms.Button
            $btnNao.Text = "Não (Esc)"
            $btnNao.Location = New-Object System.Drawing.Point(180,100)
            $btnNao.DialogResult = "No"
            $form.Controls.Add($btnNao)

            $form.AcceptButton = $btnSim
            $form.CancelButton = $btnNao

            $script:segundosRestantes = $tempoOriginal
            $timer = New-Object System.Windows.Forms.Timer
            $timer.Interval = 1000 
            $timer.add_Tick({
                $script:segundosRestantes--
                $label.Text = "Imprimindo: $($job.DocumentName)`n`nImprimir automaticamente em: $script:segundosRestantes segundos"
                if ($script:segundosRestantes -le 0) {
                    $timer.Stop()
                    $form.DialogResult = [System.Windows.Forms.DialogResult]::Yes
                    $form.Close()
                }
            })

            $timer.Start()
            $resultado = $form.ShowDialog()
            $timer.Stop()

            # REGISTRA O ID PARA NÃO REPETIR
            $ultimoJobId = $job.ID

            if ($resultado -eq "Yes") {
                $printer = Get-CimInstance -Query "SELECT * FROM Win32_Printer WHERE Name = '$printerName'"
                $printer | Invoke-CimMethod -MethodName "Resume"
                Resume-PrintJob -PrinterName $printerName -ID $job.ID
                
                # Aguarda o documento sair da fila
                while ((Get-PrintJob -PrinterName $printerName -ID $job.ID -ErrorAction SilentlyContinue)) { 
                    Start-Sleep -Milliseconds 500 
                }
                
                Start-Sleep -Seconds 2
                $printer | Invoke-CimMethod -MethodName "Pause"
            } 
            else {
                Remove-PrintJob -PrinterName $printerName -ID $job.ID
                Start-Sleep -Seconds 2
            }
        }
    } catch { }
    
    # Se a fila estiver vazia, resetamos o ID para permitir novas impressões
    if (!(Get-PrintJob -PrinterName $printerName -ErrorAction SilentlyContinue)) {
        $ultimoJobId = 0
    }

    Start-Sleep -Milliseconds 800
}