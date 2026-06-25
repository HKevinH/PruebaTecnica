unit ClientBusiness;

interface

uses
  System.SysUtils,
  System.Classes,
  System.Math,
  Data.DB,
  ClientModule;

type
  TClientBusiness = class(TComponent)
  public
    function Conectar(const DBPath: string): string;
    procedure NuevoCliente;
    procedure GuardarCliente;
    procedure CancelarCliente;
    procedure EliminarCliente;
    procedure NuevoProducto;
    procedure GuardarProducto;
    procedure CancelarProducto;
    procedure EliminarProducto;
    procedure NuevaFactura;
    procedure GuardarFactura;
    procedure CancelarFactura;
    procedure EliminarFactura;
    procedure NuevoDetalle;
    procedure GuardarDetalle;
    procedure CancelarDetalle;
    procedure EliminarDetalle;
    function CalcularSalario(const Nombre: string; Horas: Integer): string;
  end;

var
  ClientBusiness1: TClientBusiness;

implementation

function RequireDataSet(const DataSet: TDataSet; const MessageText: string): TDataSet;
begin
  if not Assigned(DataSet) then
    raise Exception.Create(MessageText);
  Result := DataSet;
end;

function TClientBusiness.Conectar(const DBPath: string): string;
begin
  Result := ClientModule1.Conectar(DBPath);
end;

procedure TClientBusiness.NuevoCliente;
begin
  RequireDataSet(ClientModule1.Clientes, 'No hay dataset de clientes disponible.').Append;
end;

procedure TClientBusiness.GuardarCliente;
var
  DataSet: TDataSet;
begin
  DataSet := RequireDataSet(ClientModule1.Clientes, 'No hay dataset de clientes disponible.');
  if DataSet.State in [dsInsert, dsEdit] then
  begin
    if Trim(DataSet.FieldByName('NOMBRE_CLIENTE').AsString) = '' then
      raise Exception.Create('El nombre del cliente es obligatorio.');
    DataSet.Post;
    ClientModule1.SaveCliente;
    ClientModule1.RefreshClientes;
  end;
end;

procedure TClientBusiness.CancelarCliente;
begin
  if ClientModule1.Clientes.State in [dsInsert, dsEdit] then
    ClientModule1.Clientes.Cancel;
end;

procedure TClientBusiness.EliminarCliente;
begin
  ClientModule1.DeleteCliente;
  ClientModule1.RefreshClientes;
  ClientModule1.RefreshCabeza;
  ClientModule1.RefreshDetalle;
end;

procedure TClientBusiness.NuevoProducto;
begin
  RequireDataSet(ClientModule1.Productos, 'No hay dataset de productos disponible.').Append;
end;

procedure TClientBusiness.GuardarProducto;
var
  DataSet: TDataSet;
begin
  DataSet := RequireDataSet(ClientModule1.Productos, 'No hay dataset de productos disponible.');
  if DataSet.State in [dsInsert, dsEdit] then
  begin
    if Trim(DataSet.FieldByName('NOMBRE_PRODUCTO').AsString) = '' then
      raise Exception.Create('El nombre del producto es obligatorio.');
    if DataSet.FieldByName('VALOR').AsFloat < 0 then
      raise Exception.Create('El valor no puede ser negativo.');
    DataSet.Post;
    ClientModule1.SaveProducto;
    ClientModule1.RefreshProductos;
  end;
end;

procedure TClientBusiness.CancelarProducto;
begin
  if ClientModule1.Productos.State in [dsInsert, dsEdit] then
    ClientModule1.Productos.Cancel;
end;

procedure TClientBusiness.EliminarProducto;
begin
  ClientModule1.DeleteProducto;
  ClientModule1.RefreshProductos;
  ClientModule1.RefreshDetalle;
end;

procedure TClientBusiness.NuevaFactura;
var
  DataSet: TDataSet;
begin
  DataSet := RequireDataSet(ClientModule1.Cabeza, 'No hay dataset de facturas disponible.');
  DataSet.Append;
  DataSet.FieldByName('FECHA').AsString := FormatDateTime('yyyy-mm-dd', Date);
end;

procedure TClientBusiness.GuardarFactura;
var
  DataSet: TDataSet;
  NumeroFactura: Integer;
begin
  DataSet := RequireDataSet(ClientModule1.Cabeza, 'No hay dataset de facturas disponible.');
  if DataSet.State in [dsInsert, dsEdit] then
  begin
    if DataSet.FieldByName('CLIENTE').IsNull then
      raise Exception.Create('Debes seleccionar un cliente para la factura.');
    if DataSet.FieldByName('FECHA').IsNull or (Trim(DataSet.FieldByName('FECHA').AsString) = '') then
      DataSet.FieldByName('FECHA').AsString := FormatDateTime('yyyy-mm-dd', Date);
    if DataSet.FieldByName('TOTAL').IsNull then
      DataSet.FieldByName('TOTAL').AsFloat := 0;
    DataSet.Post;
    NumeroFactura := ClientModule1.SaveFactura;
    ClientModule1.RefreshCabeza;
    ClientModule1.RefreshDetalle;
    if (NumeroFactura > 0) then
      ClientModule1.Cabeza.Locate('NUMERO', NumeroFactura, []);
  end;
end;

procedure TClientBusiness.CancelarFactura;
begin
  if ClientModule1.Cabeza.State in [dsInsert, dsEdit] then
    ClientModule1.Cabeza.Cancel;
end;

procedure TClientBusiness.EliminarFactura;
begin
  ClientModule1.DeleteFactura;
  ClientModule1.RefreshCabeza;
  ClientModule1.RefreshDetalle;
end;

procedure TClientBusiness.NuevoDetalle;
var
  DataSet: TDataSet;
begin
  DataSet := RequireDataSet(ClientModule1.Detalle, 'No hay dataset de detalle disponible.');
  DataSet.Append;
  if not ClientModule1.Cabeza.IsEmpty then
    DataSet.FieldByName('NUMERO').AsInteger := ClientModule1.Cabeza.FieldByName('NUMERO').AsInteger;
  if DataSet.FindField('CANTIDAD') <> nil then
    DataSet.FieldByName('CANTIDAD').AsInteger := 1;
  if DataSet.FindField('VALOR') <> nil then
    DataSet.FieldByName('VALOR').AsFloat := 0;
end;

procedure TClientBusiness.GuardarDetalle;
var
  DataSet: TDataSet;
begin
  DataSet := RequireDataSet(ClientModule1.Detalle, 'No hay dataset de detalle disponible.');
  if DataSet.State in [dsInsert, dsEdit] then
  begin
    if DataSet.FieldByName('NUMERO').IsNull then
      raise Exception.Create('El detalle debe estar asociado a una factura.');
    if DataSet.FieldByName('PRODUCTO').IsNull then
      raise Exception.Create('Debes seleccionar un producto para el detalle.');
    if DataSet.FieldByName('CANTIDAD').AsInteger <= 0 then
      raise Exception.Create('La cantidad debe ser mayor que cero.');
    if DataSet.FieldByName('VALOR').AsFloat < 0 then
      raise Exception.Create('El precio no puede ser negativo.');
    DataSet.Post;
    ClientModule1.SaveDetalle;
    ClientModule1.RefreshDetalle;
  end;
end;

procedure TClientBusiness.CancelarDetalle;
begin
  if ClientModule1.Detalle.State in [dsInsert, dsEdit] then
    ClientModule1.Detalle.Cancel;
end;

procedure TClientBusiness.EliminarDetalle;
begin
  ClientModule1.DeleteDetalle;
  ClientModule1.RefreshDetalle;
end;

function TClientBusiness.CalcularSalario(const Nombre: string; Horas: Integer): string;
var
  HorasBase: Integer;
  HorasExtra: Integer;
  Total: Int64;
  Formato: TFormatSettings;
  TextoTotal: string;
begin
  HorasBase := Min(Horas, 48);
  HorasExtra := Max(Horas - 48, 0);
  Total := (HorasBase * 25000) + (HorasExtra * 35000);

  Formato := TFormatSettings.Create;
  Formato.ThousandSeparator := '.';
  Formato.DecimalSeparator := ',';
  TextoTotal := FormatFloat('#,##0', Total, Formato);

  Result := Format(
    'Al Empleado %s se le debe pagar la suma de %s pesos.',
    [Trim(Nombre), TextoTotal]);
end;

end.
