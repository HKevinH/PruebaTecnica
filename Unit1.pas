unit Unit1;

interface

uses
  Winapi.Windows, Winapi.Messages,
  System.SysUtils, System.Variants, System.Classes,
  Vcl.Graphics, Vcl.Controls, Vcl.Forms,
  Vcl.Dialogs, Vcl.StdCtrls, Vcl.ExtCtrls;

type
  TForm1 = class(TForm)
    btnCalcular: TButton;
    edtHoras: TEdit;
    edtNombre: TEdit;
    Label1: TLabel;
    Label2: TLabel;
    lblResultado: TLabel;
    procedure btnCalcularClick(Sender: TObject);
  private
    function FormatearPesos(Valor: Currency): string;
  public
  end;

var
  Form1: TForm1;

implementation

{$R *.dfm}

function TForm1.FormatearPesos(Valor: Currency): string;
var
  S: string;
  I, Grupo: Integer;
begin
  S := IntToStr(Round(Valor));
  Result := '';
  Grupo := 0;
  for I := Length(S) downto 1 do
  begin
    Result := S[I] + Result;
    Inc(Grupo);
    if (Grupo mod 3 = 0) and (I > 1) then
      Result := '.' + Result;
  end;
end;

procedure TForm1.btnCalcularClick(Sender: TObject);
var
  Nombre: string;
  Horas: Integer;
  Salario: Currency;
begin
  Nombre := Trim(edtNombre.Text);

  if Nombre = '' then
  begin
    ShowMessage('Ingrese el nombre del empleado');
    Exit;
  end;

  Horas := StrToIntDef(edtHoras.Text, -1);

  if Horas < 0 then
  begin
    ShowMessage('Ingrese una cantidad v�lida de horas');
    Exit;
  end;

  if Horas <= 48 then
    Salario := Horas * 25000
  else
    Salario := (48 * 25000) + ((Horas - 48) * 35000);

  lblResultado.Caption :=
    Format('Al Empleado %s se le debe pagar la suma de %s pesos',
      [Nombre, FormatearPesos(Salario)]);
end;

end.
