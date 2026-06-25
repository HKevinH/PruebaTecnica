object Form1: TForm1
  Left = 0
  Top = 0
  Align = alClient
  Caption = 'C'#225'lculo Salario Semanal'
  ClientHeight = 267
  ClientWidth = 305
  Color = clBtnFace
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -12
  Font.Name = 'Segoe UI'
  Font.Style = []
  TextHeight = 15
  object Label1: TLabel
    Left = 24
    Top = 48
    Width = 100
    Height = 15
    Caption = 'Nombre Empleado'
  end
  object Label2: TLabel
    Left = 24
    Top = 130
    Width = 90
    Height = 15
    Caption = 'Horas Trabajadas'
  end
  object lblResultado: TLabel
    Left = 24
    Top = 197
    Width = 52
    Height = 15
    Caption = 'Resultado'
  end
  object btnCalcular: TButton
    Left = 24
    Top = 232
    Width = 257
    Height = 27
    Caption = 'Calcular Salario'
    TabOrder = 0
    OnClick = btnCalcularClick
  end
  object edtHoras: TEdit
    Left = 24
    Top = 162
    Width = 257
    Height = 23
    HelpType = htKeyword
    TabOrder = 1
    TextHint = 'Ej: 8'
  end
  object edtNombre: TEdit
    Left = 24
    Top = 82
    Width = 257
    Height = 23
    TabOrder = 2
    TextHint = 'Ej: David'
  end
end
