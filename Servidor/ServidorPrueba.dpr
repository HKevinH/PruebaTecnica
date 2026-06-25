program ServidorPrueba;

uses
  Vcl.Forms,
  FireDAC.DApt,
  FireDAC.VCLUI.Wait,
  ServerContainer in 'ServerContainer.pas' {Form2};

{$R *.res}

begin
  Application.Initialize;
  Application.MainFormOnTaskbar := True;
  Application.CreateForm(TForm2, Form2);
  Application.Run;
end.
