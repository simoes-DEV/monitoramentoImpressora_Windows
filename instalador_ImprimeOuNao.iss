[Setup]
AppName=Monitor de Impressão Universal
AppVersion=1.0
DefaultDirName=C:\scripts
DisableDirPage=yes
OutputDir=.
OutputBaseFilename=Instalador_Monitor_Universal
PrivilegesRequired=admin

[Files]
Source: "imprimeOuNao.ps1"; DestDir: "{app}"; Flags: ignoreversion
Source: "iniciar_impressao.vbs"; DestDir: "{app}"; Flags: ignoreversion

[Icons]
Name: "{userstartup}\Monitor de Impressão"; FileName: "{app}\iniciar_impressao.vbs"

[Code]
var
  UsagePage: TInputQueryWizardPage;

procedure InitializeWizard;
begin
  UsagePage := CreateInputQueryPage(wpWelcome,
    'Configuração da Impressora', 'Qual impressora deseja monitorar?',
    'Digite o nome EXATO da impressora conforme aparece no Painel de Controle:');
  UsagePage.Add('Nome da Impressora:', False);
  UsagePage.Values[0] := 'MP-4200 TH';
end;

procedure CurStepChanged(CurStep: TSetupStep);
var
  PrinterName: String;
  ResultCode: Integer;
  ShellCommand: String;
begin
  if CurStep = ssPostInstall then
  begin
    PrinterName := UsagePage.Values[0];
    
    // 1. Salva o nome no arquivo de configuração
    SaveStringToFile(ExpandConstant('{app}\config.txt'), PrinterName, False);

    // 2. COMANDO MÁGICO: Pausa a impressora via PowerShell (em modo invisível)
    // Usamos o PowerShell aqui porque ele é mais preciso que o rundll32 para nomes com espaços
    ShellCommand := '/c powershell.exe -Command "Get-CimInstance -Query \"SELECT * FROM Win32_Printer WHERE Name = ''' + PrinterName + '''\" | Invoke-CimMethod -MethodName "Pause""';
    
    // Executa o comando de pausa sem mostrar janela
    Exec('cmd.exe', ShellCommand, '', SW_HIDE, ewWaitUntilTerminated, ResultCode);
  end;
end;