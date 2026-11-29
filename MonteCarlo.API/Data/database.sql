/* ============================================================
   Sistema de Gestion de Reservas - Mirador Monte Carlo
   Script de creacion de esquema (DER) - VERSION 2
   Motor: SQL Server
   Uso: Ejecutar completo. Luego, en SSMS -> Database Diagrams
        -> New Database Diagram -> agregar todas las tablas,
        y la herramienta genera el DER automaticamente a partir
        de las llaves foraneas aqui definidas.
   Nota: Para modificar el modelo, edita este archivo y
         vuelve a ejecutarlo (usa DROP + CREATE controlado).

   ------------------------------------------------------------
   CAMBIOS RESPECTO A LA VERSION 1 (basados en historias de
   usuario corregidas + documento de flujo):

   1. Reserva: se agregan CodigoReserva (busqueda sin login),
      RequiereAsignacionManual (HU-MES-005/006), FechaAtencion
      (HU-OPE-003), MotivoCancelacion e IdCierreEventual
      (HU-RES-006, HU-CFG-003, HU-REP-002).
   2. Usuario: se agregan IntentosFallidos y FechaBloqueoHasta
      (HU-AUT-001) para bloqueo temporal por intentos fallidos.
   3. Nueva tabla TokenRecuperacionContrasena (HU-AUT-003).
   4. Nueva tabla ConfiguracionSistema, clave/valor con
      auditoria de quien y cuando modifico (HU-CFG-001). Ya no
      se hardcodea el umbral de 4 personas.
   5. Nuevas tablas CierreFijo y CierreEventual (HU-CFG-002 y
      HU-CFG-003).
   6. Nueva tabla HistorialCierre: log de auditoria separado
      (registrar/eliminar) para cierres fijos y eventuales,
      con administrador responsable, fecha y motivo
      (HU-CFG-004).
   7. Nuevas tablas Producto, MetodoPago, Venta y DetalleVenta
      para el modulo de consumo y ventas (HU-CON-001/002/003),
      incluyendo precio historico por venta (no referencia el
      precio vigente del catalogo).
   8. El chatbot (modulo CHB) reutiliza el motor de reservas
      existente y no requiere tablas propias.

   ------------------------------------------------------------
   CAMBIOS ADICIONALES (automatizacion de asignacion de mesas
   por combinacion):

   9. Reserva.IdMesa se elimina. La relacion Reserva-Mesa pasa
      a ser N*N via la nueva tabla ReservaMesa, ya que una
      reserva puede necesitar 1 o 2 mesas combinadas (mesas
      adyacentes). ReservaMesa es la unica fuente de verdad,
      incluso cuando la reserva usa una sola mesa.
   10. Nuevas claves en ConfiguracionSistema: DuracionReservaMinutos
      (duracion estimada de un turno, antes hardcodeada en 90
      minutos; se usa para solapamiento y disponibilidad),
      VentanaAlertaReservaProximaMinutos (ventana de bloqueo
      para no asignar un walk-in a una mesa con una reserva
      confirmada por llegar), y AnticipacionRecordatorioHoras
      (HU-CFG-006 / HU-NOT-003, cuanto antes de la reserva se
      envia el recordatorio al cliente).
   11. ConfiguracionSistema agrega Etiqueta y Descripcion: la
      pantalla de Parametros es dinamica (pinta lo que exista
      en la tabla, sin un set fijo de claves), y estas columnas
      permiten que una clave nueva traiga su propio nombre
      amigable y texto de ayuda sin tocar codigo.
   12. Nueva clave IntervaloCalendarioDisponibilidadMinutos:
      intervalo entre horarios de llegada ofrecidos en el
      calendario de disponibilidad (HU-RES-002), antes
      hardcodeado en 30 minutos en el codigo.
   13. Catalogo de productos (HU-CON-001): nueva tabla
      CategoriaProducto (categorias que cualquier administrador
      crea, renombra, reordena y deshabilita; solo se elimina una
      sin productos). Producto reemplaza la columna de texto Categoria por
      IdCategoria (FK) y su Nombre pasa a ser unico. Nueva tabla
      HistorialCatalogo: auditoria de cambios de productos y
      categorias (quien, cuando y que cambio). Para una base ya
      creada, ver alter_database-3.sql (incluye datos de prueba
      opcionales).
   15. Ventas y cuenta de mesa (HU-CON-002 / HU-CON-003): Venta gana
      Estado (Abierta / Cobrada / Anulada), datos de cobro y de
      anulacion y RowVersion; nueva tabla PedidoVenta (una ronda de
      pedido dentro de una cuenta); DetalleVenta pertenece a un
      pedido y se anula sin borrarse. Para una base ya creada, ver
      alter_database-5.sql.
   14. HistorialHorarioOperacion (HU-CFG-005): auditoria por cada
      dia creado o modificado, con valores anteriores/nuevos,
      administrador responsable e identificador comun del guardado
      por lote. Para una base ya creada, ver alter_database-4.sql.
   ============================================================ */

IF DB_ID('MonteCarlo') IS NULL
    CREATE DATABASE MonteCarlo;
GO

USE MonteCarlo;
GO

/* ------------------------------------------------------------
   Limpieza (orden inverso a las dependencias) para permitir
   re-ejecutar el script cuantas veces sea necesario
   ------------------------------------------------------------ */
IF OBJECT_ID('dbo.HistorialUsuario', 'U') IS NOT NULL DROP TABLE dbo.HistorialUsuario;
IF OBJECT_ID('dbo.HistorialCatalogo', 'U') IS NOT NULL DROP TABLE dbo.HistorialCatalogo;
IF OBJECT_ID('dbo.HistorialMetodoPago', 'U') IS NOT NULL DROP TABLE dbo.HistorialMetodoPago;
IF OBJECT_ID('dbo.DetalleVenta', 'U') IS NOT NULL DROP TABLE dbo.DetalleVenta;
IF OBJECT_ID('dbo.PedidoVenta', 'U') IS NOT NULL DROP TABLE dbo.PedidoVenta;
IF OBJECT_ID('dbo.Venta', 'U') IS NOT NULL DROP TABLE dbo.Venta;
IF OBJECT_ID('dbo.TokenRecuperacionContrasena', 'U') IS NOT NULL DROP TABLE dbo.TokenRecuperacionContrasena;
IF OBJECT_ID('dbo.ConfiguracionSistema', 'U') IS NOT NULL DROP TABLE dbo.ConfiguracionSistema;
IF OBJECT_ID('dbo.HistorialCierre', 'U') IS NOT NULL DROP TABLE dbo.HistorialCierre;
IF OBJECT_ID('dbo.Notificacion', 'U') IS NOT NULL DROP TABLE dbo.Notificacion;
IF OBJECT_ID('dbo.ReservaMesa', 'U') IS NOT NULL DROP TABLE dbo.ReservaMesa;
IF OBJECT_ID('dbo.Reserva', 'U') IS NOT NULL DROP TABLE dbo.Reserva;
IF OBJECT_ID('dbo.CierreEventual', 'U') IS NOT NULL DROP TABLE dbo.CierreEventual;
IF OBJECT_ID('dbo.CierreFijo', 'U') IS NOT NULL DROP TABLE dbo.CierreFijo;
IF OBJECT_ID('dbo.Producto', 'U') IS NOT NULL DROP TABLE dbo.Producto;
IF OBJECT_ID('dbo.CategoriaProducto', 'U') IS NOT NULL DROP TABLE dbo.CategoriaProducto;
IF OBJECT_ID('dbo.MetodoPago', 'U') IS NOT NULL DROP TABLE dbo.MetodoPago;
IF OBJECT_ID('dbo.HistorialHorarioOperacion', 'U') IS NOT NULL DROP TABLE dbo.HistorialHorarioOperacion;
IF OBJECT_ID('dbo.HorarioOperacion', 'U') IS NOT NULL DROP TABLE dbo.HorarioOperacion;
IF OBJECT_ID('dbo.Usuario', 'U') IS NOT NULL DROP TABLE dbo.Usuario;
IF OBJECT_ID('dbo.Mesa', 'U') IS NOT NULL DROP TABLE dbo.Mesa;
IF OBJECT_ID('dbo.Cliente', 'U') IS NOT NULL DROP TABLE dbo.Cliente;
IF OBJECT_ID('dbo.EstadoReserva', 'U') IS NOT NULL DROP TABLE dbo.EstadoReserva;
GO

/* ------------------------------------------------------------
   Catalogo: EstadoReserva
   (Pendiente, Confirmada, Cancelada, Finalizada, No Show)
   ------------------------------------------------------------ */
CREATE TABLE dbo.EstadoReserva (
    IdEstadoReserva INT IDENTITY(1,1) NOT NULL,
    Nombre          NVARCHAR(30)  NOT NULL,
    Descripcion     NVARCHAR(200) NULL,
    CONSTRAINT PK_EstadoReserva PRIMARY KEY (IdEstadoReserva),
    CONSTRAINT UQ_EstadoReserva_Nombre UNIQUE (Nombre)
);
GO

/* ------------------------------------------------------------
   Entidad: Cliente
   Datos capturados al reservar (sin cuenta / sin login)
   ------------------------------------------------------------ */
CREATE TABLE dbo.Cliente (
    IdCliente         INT IDENTITY(1,1) NOT NULL,
    Nombre            NVARCHAR(80)  NOT NULL,
    Apellido          NVARCHAR(80)  NULL,
    Telefono          NVARCHAR(20)  NOT NULL,
    CorreoElectronico NVARCHAR(120) NULL,
    FechaCreacion     DATETIME2     NOT NULL DEFAULT SYSDATETIME(),
    CONSTRAINT PK_Cliente PRIMARY KEY (IdCliente)
);
GO

/* ------------------------------------------------------------
   Entidad: Mesa
   ------------------------------------------------------------ */
CREATE TABLE dbo.Mesa (
    IdMesa     INT IDENTITY(1,1) NOT NULL,
    NumeroMesa INT           NOT NULL,
    Capacidad  INT           NOT NULL,
    Estado     NVARCHAR(20)  NOT NULL DEFAULT 'Disponible',
    PosX       INT           NOT NULL DEFAULT 0, -- posicion en el canvas del editor visual de mesas
    PosY       INT           NOT NULL DEFAULT 0,
    CONSTRAINT PK_Mesa PRIMARY KEY (IdMesa),
    CONSTRAINT UQ_Mesa_Numero UNIQUE (NumeroMesa),
    CONSTRAINT CK_Mesa_Capacidad CHECK (Capacidad > 0)
);
GO

/* ------------------------------------------------------------
   Entidad: Usuario (Administrador del modulo administrativo)
   Independiente del flujo de reservas
   HU-AUT-001: intentos fallidos + bloqueo temporal
   HU-AUT-003: recuperacion de contrasena (ver tabla aparte)
   HU-AUT-005/006: Rol distingue Administrador (puede crear/desactivar
        otras cuentas) de Operador (no puede)
   ------------------------------------------------------------ */
CREATE TABLE dbo.Usuario (
    IdUsuario          INT IDENTITY(1,1) NOT NULL,
    NombreUsuario      NVARCHAR(50)  NOT NULL,
    NombreCompleto     NVARCHAR(120) NOT NULL,
    CorreoElectronico  NVARCHAR(120) NOT NULL,
    CorreoPersonal     NVARCHAR(120) NULL, -- Backup para recuperacion de contrasena (HU-AUT-003)
    Rol                NVARCHAR(20)  NOT NULL DEFAULT 'Operador', -- 'Administrador' / 'Operador'
    ContrasenaHash     NVARCHAR(255) NOT NULL,
    Activo             BIT           NOT NULL DEFAULT 1,
    IntentosFallidos   INT           NOT NULL DEFAULT 0,
    FechaBloqueoHasta  DATETIME2     NULL, -- NULL = no bloqueado
    FechaCreacion      DATETIME2     NOT NULL DEFAULT SYSDATETIME(),
    CONSTRAINT PK_Usuario PRIMARY KEY (IdUsuario),
    CONSTRAINT UQ_Usuario_NombreUsuario UNIQUE (NombreUsuario),
    CONSTRAINT UQ_Usuario_Correo UNIQUE (CorreoElectronico),
    CONSTRAINT CK_Usuario_Rol CHECK (Rol IN ('Administrador', 'Operador'))
);
GO

/* ------------------------------------------------------------
   Catalogo: HorarioOperacion
   Define franjas de atencion por dia de semana (HU-CFG-005)
   ------------------------------------------------------------ */
CREATE TABLE dbo.HorarioOperacion (
    IdHorarioOperacion INT IDENTITY(1,1) NOT NULL,
    DiaSemana          TINYINT NOT NULL, -- 0=Domingo ... 6=Sabado
    HoraApertura       TIME    NOT NULL,
    HoraCierre         TIME    NOT NULL,
    Activo             BIT     NOT NULL DEFAULT 1,
    CONSTRAINT PK_HorarioOperacion PRIMARY KEY (IdHorarioOperacion),
    CONSTRAINT CK_HorarioOperacion_Rango CHECK (HoraCierre > HoraApertura),
    CONSTRAINT CK_HorarioOperacion_Dia CHECK (DiaSemana BETWEEN 0 AND 6)
);
GO

/* ------------------------------------------------------------
   Entidad: HistorialHorarioOperacion (HU-CFG-005)
   Auditoria de cada dia de operacion creado o modificado.
   Una operacion de guardado por lote comparte IdOperacion entre
   sus filas; no se registran cambios sin diferencias efectivas.
   ------------------------------------------------------------ */
CREATE TABLE dbo.HistorialHorarioOperacion (
    IdHistorialHorarioOperacion INT IDENTITY(1,1) NOT NULL,
    IdOperacion                 UNIQUEIDENTIFIER NOT NULL,
    IdHorarioOperacion          INT              NOT NULL,
    DiaSemana                   TINYINT          NOT NULL, -- 0=Domingo ... 6=Sabado
    Accion                      NVARCHAR(20)     NOT NULL, -- 'Creado' / 'Modificado'
    HoraAperturaAnterior        TIME             NULL,
    HoraAperturaNueva           TIME             NOT NULL,
    HoraCierreAnterior          TIME             NULL,
    HoraCierreNuevo             TIME             NOT NULL,
    ActivoAnterior              BIT              NULL,
    ActivoNuevo                 BIT              NOT NULL,
    IdUsuario                   INT              NOT NULL, -- administrador responsable
    Fecha                       DATETIME2        NOT NULL CONSTRAINT DF_HistorialHorarioOperacion_Fecha DEFAULT SYSDATETIME(),
    CONSTRAINT PK_HistorialHorarioOperacion PRIMARY KEY (IdHistorialHorarioOperacion),
    CONSTRAINT CK_HistorialHorarioOperacion_Dia CHECK (DiaSemana BETWEEN 0 AND 6),
    CONSTRAINT CK_HistorialHorarioOperacion_Accion CHECK (Accion IN ('Creado', 'Modificado')),
    CONSTRAINT CK_HistorialHorarioOperacion_RangoNuevo CHECK (HoraCierreNuevo > HoraAperturaNueva),
    CONSTRAINT CK_HistorialHorarioOperacion_ValoresAnteriores CHECK (
        (Accion = 'Creado' AND HoraAperturaAnterior IS NULL AND HoraCierreAnterior IS NULL AND ActivoAnterior IS NULL) OR
        (Accion = 'Modificado' AND HoraAperturaAnterior IS NOT NULL AND HoraCierreAnterior IS NOT NULL AND
         ActivoAnterior IS NOT NULL AND HoraCierreAnterior > HoraAperturaAnterior)
    ),
    CONSTRAINT CK_HistorialHorarioOperacion_CambioEfectivo CHECK (
        Accion = 'Creado' OR HoraAperturaAnterior <> HoraAperturaNueva OR
        HoraCierreAnterior <> HoraCierreNuevo OR ActivoAnterior <> ActivoNuevo
    ),
    CONSTRAINT FK_HistorialHorarioOperacion_Horario
        FOREIGN KEY (IdHorarioOperacion) REFERENCES dbo.HorarioOperacion (IdHorarioOperacion),
    CONSTRAINT FK_HistorialHorarioOperacion_Usuario
        FOREIGN KEY (IdUsuario) REFERENCES dbo.Usuario (IdUsuario)
);
GO

/* ------------------------------------------------------------
   Catalogo: MetodoPago (HU-CON-002 / HU-CON-003 / HU-REP-003)
   ------------------------------------------------------------ */
CREATE TABLE dbo.MetodoPago (
    IdMetodoPago INT IDENTITY(1,1) NOT NULL,
    Nombre       NVARCHAR(30) NOT NULL,
    Activo       BIT NOT NULL DEFAULT 1,
    CONSTRAINT PK_MetodoPago PRIMARY KEY (IdMetodoPago),
    CONSTRAINT UQ_MetodoPago_Nombre UNIQUE (Nombre)
);
GO

/* ------------------------------------------------------------
   Entidad: HistorialMetodoPago
   Auditoría de creación y cambios efectivos de métodos de pago.
   ------------------------------------------------------------ */
CREATE TABLE dbo.HistorialMetodoPago (
    IdHistorialMetodoPago INT IDENTITY(1,1) NOT NULL,
    IdOperacion           UNIQUEIDENTIFIER NOT NULL,
    IdMetodoPago          INT              NOT NULL,
    Accion                NVARCHAR(20)     NOT NULL, -- 'Creado' / 'Modificado'
    NombreAnterior        NVARCHAR(30)     NULL,
    NombreNuevo           NVARCHAR(30)     NOT NULL,
    ActivoAnterior        BIT              NULL,
    ActivoNuevo           BIT              NOT NULL,
    IdUsuario             INT              NOT NULL, -- administrador responsable
    Fecha                 DATETIME2        NOT NULL CONSTRAINT DF_HistorialMetodoPago_Fecha DEFAULT SYSDATETIME(),
    CONSTRAINT PK_HistorialMetodoPago PRIMARY KEY (IdHistorialMetodoPago),
    CONSTRAINT CK_HistorialMetodoPago_Accion CHECK (Accion IN ('Creado', 'Modificado')),
    CONSTRAINT CK_HistorialMetodoPago_ValoresAnteriores CHECK (
        (Accion = 'Creado' AND NombreAnterior IS NULL AND ActivoAnterior IS NULL) OR
        (Accion = 'Modificado' AND NombreAnterior IS NOT NULL AND ActivoAnterior IS NOT NULL)
    ),
    CONSTRAINT CK_HistorialMetodoPago_CambioEfectivo CHECK (
        Accion = 'Creado' OR NombreAnterior <> NombreNuevo OR ActivoAnterior <> ActivoNuevo
    ),
    CONSTRAINT FK_HistorialMetodoPago_Metodo
        FOREIGN KEY (IdMetodoPago) REFERENCES dbo.MetodoPago (IdMetodoPago),
    CONSTRAINT FK_HistorialMetodoPago_Usuario
        FOREIGN KEY (IdUsuario) REFERENCES dbo.Usuario (IdUsuario)
);
GO

/* ------------------------------------------------------------
   Catalogo: CategoriaProducto (HU-CON-001)
   Categorias del menu. Cualquier administrador las crea,
   renombra, reordena y deshabilita; solo se elimina una sin
   productos. Deshabilitar
   una categoria deshabilita todos sus productos (regla de la
   aplicacion). El color de la interfaz se deriva de IdCategoria
   (no se guarda). Orden no es unico para poder intercambiar
   posiciones entre dos categorias.
   ------------------------------------------------------------ */
CREATE TABLE dbo.CategoriaProducto (
    IdCategoria   INT IDENTITY(1,1) NOT NULL,
    Nombre        NVARCHAR(50) NOT NULL,
    Orden         INT          NOT NULL,
    Activa        BIT          NOT NULL DEFAULT 1,
    FechaCreacion DATETIME2    NOT NULL DEFAULT SYSDATETIME(),
    CONSTRAINT PK_CategoriaProducto PRIMARY KEY (IdCategoria),
    CONSTRAINT UQ_CategoriaProducto_Nombre UNIQUE (Nombre),
    CONSTRAINT CK_CategoriaProducto_Orden CHECK (Orden > 0)
);
GO

/* ------------------------------------------------------------
   Entidad: Producto (HU-CON-001)
   Catalogo de productos vendibles (consumo en mesa o takeout).
   Precio en colones (CRC). Un producto con ventas no se
   elimina: se deshabilita (Disponible = 0) para conservar el historial
   de ventas. Solo se elimina uno sin ventas.
   ------------------------------------------------------------ */
CREATE TABLE dbo.Producto (
    IdProducto    INT IDENTITY(1,1) NOT NULL,
    Nombre        NVARCHAR(100)  NOT NULL,
    IdCategoria   INT            NOT NULL,
    Precio        DECIMAL(10,2)  NOT NULL,
    Disponible    BIT            NOT NULL DEFAULT 1,
    FechaCreacion DATETIME2      NOT NULL DEFAULT SYSDATETIME(),
    CONSTRAINT PK_Producto PRIMARY KEY (IdProducto),
    CONSTRAINT UQ_Producto_Nombre UNIQUE (Nombre),
    CONSTRAINT CK_Producto_Precio CHECK (Precio >= 0),
    CONSTRAINT FK_Producto_Categoria
        FOREIGN KEY (IdCategoria) REFERENCES dbo.CategoriaProducto (IdCategoria)
);
GO

/* ------------------------------------------------------------
   Entidad: HistorialCatalogo (HU-CON-001)
   Auditoria de productos y categorias. Una fila por campo
   cambiado.
   - Producto: Creado, Editado (Campo = Nombre / Precio /
     Categoria), Habilitado, Deshabilitado.
   - Categoria: Creado, Editado (Campo = Nombre), Reordenado
     (Campo = Posicion), Habilitado, Deshabilitado.
   Precio se guarda como numero en colones sin formato. Motivo
   explica los cambios en cascada (ej. un producto deshabilitado
   porque se deshabilito su categoria). Una sola tabla para
   paginar y filtrar el historial general sin UNION.
   ------------------------------------------------------------ */
CREATE TABLE dbo.HistorialCatalogo (
    IdHistorialCatalogo INT IDENTITY(1,1) NOT NULL,
    TipoElemento        NVARCHAR(10)  NOT NULL, -- 'Producto' / 'Categoria'
    IdProducto          INT           NULL, -- NULL si el producto se elimino
    IdCategoria         INT           NULL, -- NULL si la categoria se elimino
    NombreElemento      NVARCHAR(100) NULL, -- nombre del producto o categoria eliminados
    Accion              NVARCHAR(20)  NOT NULL,
    Campo               NVARCHAR(30)  NULL,
    ValorAnterior       NVARCHAR(200) NULL,
    ValorNuevo          NVARCHAR(200) NULL,
    Motivo              NVARCHAR(300) NULL,
    IdUsuario           INT           NOT NULL, -- administrador responsable
    Fecha               DATETIME2     NOT NULL DEFAULT SYSDATETIME(),
    CONSTRAINT PK_HistorialCatalogo PRIMARY KEY (IdHistorialCatalogo),
    CONSTRAINT CK_HistorialCatalogo_Tipo CHECK (TipoElemento IN ('Producto', 'Categoria')),
    CONSTRAINT CK_HistorialCatalogo_Accion CHECK (Accion IN ('Creado', 'Editado', 'Reordenado', 'Habilitado', 'Deshabilitado', 'Eliminado')),
    CONSTRAINT CK_HistorialCatalogo_Elemento CHECK (
        (TipoElemento = 'Producto'  AND (IdProducto  IS NOT NULL OR NombreElemento IS NOT NULL) AND IdCategoria IS NULL) OR
        (TipoElemento = 'Categoria' AND (IdCategoria IS NOT NULL OR NombreElemento IS NOT NULL) AND IdProducto  IS NULL)
    ),
    CONSTRAINT CK_HistorialCatalogo_Campo CHECK (
        (Accion IN ('Editado', 'Reordenado') AND Campo IS NOT NULL) OR
        (Accion NOT IN ('Editado', 'Reordenado'))
    ),
    CONSTRAINT FK_HistorialCatalogo_Producto
        FOREIGN KEY (IdProducto) REFERENCES dbo.Producto (IdProducto) ON DELETE SET NULL,
    CONSTRAINT FK_HistorialCatalogo_Categoria
        FOREIGN KEY (IdCategoria) REFERENCES dbo.CategoriaProducto (IdCategoria) ON DELETE SET NULL,
    CONSTRAINT FK_HistorialCatalogo_Usuario
        FOREIGN KEY (IdUsuario) REFERENCES dbo.Usuario (IdUsuario)
);
GO

/* ------------------------------------------------------------
   Entidad: HistorialUsuario (HU-AUT-007)
   Auditoria de cuentas de administrador: quien creo, edito,
   deshabilito o habilito una cuenta. Una fila por campo cambiado
   en una edicion (Campo obligatorio) y una fila por alta,
   deshabilitacion o habilitacion. Nunca guarda contrasenas.
   IdUsuario = administrador responsable; IdUsuarioAfectado = la
   cuenta que cambio. Las cuentas no se eliminan (FK sin cascada).
   ------------------------------------------------------------ */
CREATE TABLE dbo.HistorialUsuario (
    IdHistorialUsuario    INT IDENTITY(1,1) NOT NULL,
    IdUsuarioAfectado     INT           NOT NULL,
    NombreUsuarioAfectado NVARCHAR(120) NOT NULL, -- nombre completo al momento del cambio
    Accion                NVARCHAR(20)  NOT NULL,
    Campo                 NVARCHAR(30)  NULL,
    ValorAnterior         NVARCHAR(200) NULL,
    ValorNuevo            NVARCHAR(200) NULL,
    Motivo                NVARCHAR(300) NULL,
    IdUsuario             INT           NOT NULL, -- administrador responsable
    Fecha                 DATETIME2     NOT NULL DEFAULT SYSDATETIME(),
    CONSTRAINT PK_HistorialUsuario PRIMARY KEY (IdHistorialUsuario),
    CONSTRAINT CK_HistorialUsuario_Accion CHECK (Accion IN ('Creada', 'Editada', 'Deshabilitada', 'Habilitada')),
    CONSTRAINT CK_HistorialUsuario_Campo CHECK (
        (Accion = 'Editada' AND Campo IS NOT NULL) OR (Accion <> 'Editada')
    ),
    CONSTRAINT FK_HistorialUsuario_Afectado
        FOREIGN KEY (IdUsuarioAfectado) REFERENCES dbo.Usuario (IdUsuario),
    CONSTRAINT FK_HistorialUsuario_Usuario
        FOREIGN KEY (IdUsuario) REFERENCES dbo.Usuario (IdUsuario)
);
GO

/* ------------------------------------------------------------
   Entidad: CierreFijo (HU-CFG-002)
   Dias de la semana marcados como cierre recurrente.
   Al quitarse, la fila no se borra: queda con Activo = 0 y se
   guarda quien y cuando la quito. La accion tambien queda
   registrada en HistorialCierre.
   ------------------------------------------------------------ */
CREATE TABLE dbo.CierreFijo (
    IdCierreFijo         INT IDENTITY(1,1) NOT NULL,
    DiaSemana            TINYINT   NOT NULL, -- 0=Domingo ... 6=Sabado
    FechaCreacion        DATETIME2 NOT NULL DEFAULT SYSDATETIME(),
    IdUsuarioCreacion    INT       NOT NULL,
    Activo               BIT       NOT NULL DEFAULT 1, -- 0 = cierre quitado
    FechaEliminacion     DATETIME2 NULL,
    IdUsuarioEliminacion INT       NULL,
    CONSTRAINT PK_CierreFijo PRIMARY KEY (IdCierreFijo),
    CONSTRAINT CK_CierreFijo_Dia CHECK (DiaSemana BETWEEN 0 AND 6),
    CONSTRAINT FK_CierreFijo_Usuario
        FOREIGN KEY (IdUsuarioCreacion) REFERENCES dbo.Usuario (IdUsuario),
    CONSTRAINT FK_CierreFijo_UsuarioEliminacion
        FOREIGN KEY (IdUsuarioEliminacion) REFERENCES dbo.Usuario (IdUsuario)
);
GO

-- Un solo cierre activo por dia; un dia quitado puede volver a marcarse.
CREATE UNIQUE INDEX UQ_CierreFijo_Dia ON dbo.CierreFijo (DiaSemana) WHERE Activo = 1;
GO

/* ------------------------------------------------------------
   Entidad: CierreEventual (HU-CFG-003)
   Fechas puntuales cerradas (evento, mantenimiento, etc.).
   Las filas se conservan siempre (necesario para el reporte
   de impacto de HU-REP-002, que cuenta cancelaciones en
   cascada por cierre). Al quitar un cierre se marca Activo = 0
   y se guarda quien y cuando lo quito.
   ------------------------------------------------------------ */
CREATE TABLE dbo.CierreEventual (
    IdCierreEventual     INT IDENTITY(1,1) NOT NULL,
    Fecha                DATE          NOT NULL,
    Motivo               NVARCHAR(300) NOT NULL,
    FechaCreacion        DATETIME2     NOT NULL DEFAULT SYSDATETIME(),
    IdUsuarioCreacion    INT           NOT NULL,
    Activo               BIT           NOT NULL DEFAULT 1, -- 0 = cierre quitado
    FechaEliminacion     DATETIME2     NULL,
    IdUsuarioEliminacion INT           NULL,
    CONSTRAINT PK_CierreEventual PRIMARY KEY (IdCierreEventual),
    CONSTRAINT FK_CierreEventual_Usuario
        FOREIGN KEY (IdUsuarioCreacion) REFERENCES dbo.Usuario (IdUsuario),
    CONSTRAINT FK_CierreEventual_UsuarioEliminacion
        FOREIGN KEY (IdUsuarioEliminacion) REFERENCES dbo.Usuario (IdUsuario)
);
GO

-- Un solo cierre activo por fecha; una fecha quitada puede volver a cerrarse.
CREATE UNIQUE INDEX UQ_CierreEventual_Fecha ON dbo.CierreEventual (Fecha) WHERE Activo = 1;
GO

/* ------------------------------------------------------------
   Entidad central: Reserva
   HU-RES-004/005: CodigoReserva es la llave publica de
        consulta/cancelacion sin necesidad de login.
   HU-MES-005/006: RequiereAsignacionManual marca las reservas
        que ningun mesa individual pudo cubrir automaticamente.
   HU-OPE-003: FechaAtencion registra cuando el cliente fue
        atendido.
   HU-RES-006 / HU-CFG-003: MotivoCancelacion e IdCierreEventual
        permiten distinguir cancelacion por cliente, por
        administrador, por expiracion automatica o por cierre
        administrativo (y en este ultimo caso, cual).
   Nota: ya no tiene IdMesa. La mesa (o mesas, si son 2
        combinadas) se asigna via la tabla ReservaMesa (N*N).
   HU-OPE-004: EsWalkIn marca un cliente sentado sin reserva
        previa; CodigoReserva queda NULL (indice unico filtrado)
        e IdCliente apunta al cliente centinela "Walk-in".
   ------------------------------------------------------------ */
CREATE TABLE dbo.Reserva (
    IdReserva               INT IDENTITY(1,1) NOT NULL,
    CodigoReserva           NVARCHAR(10)  NULL, -- codigo unico generado por la aplicacion; NULL si EsWalkIn
    IdCliente               INT           NOT NULL,
    IdEstadoReserva         INT           NOT NULL,
    FechaReserva            DATE          NOT NULL,
    HoraReserva             TIME          NOT NULL,
    CantidadPersonas        INT           NOT NULL,
    RequiereAsignacionManual BIT          NOT NULL DEFAULT 0,
    EsWalkIn                BIT           NOT NULL DEFAULT 0,
    FechaAtencion           DATETIME2     NULL,
    MotivoCancelacion       NVARCHAR(100) NULL, -- ej: 'Cancelacion por cliente', 'Cancelacion administrativa', 'Cierre administrativo', 'Expiracion automatica', 'Liberada sin consumo'
    IdCierreEventual        INT           NULL, -- solo si MotivoCancelacion = 'Cierre administrativo'
    Observaciones           NVARCHAR(300) NULL,
    FechaCreacion           DATETIME2     NOT NULL DEFAULT SYSDATETIME(),
    CONSTRAINT PK_Reserva PRIMARY KEY (IdReserva),
    CONSTRAINT FK_Reserva_Cliente
        FOREIGN KEY (IdCliente) REFERENCES dbo.Cliente (IdCliente),
    CONSTRAINT FK_Reserva_EstadoReserva
        FOREIGN KEY (IdEstadoReserva) REFERENCES dbo.EstadoReserva (IdEstadoReserva),
    CONSTRAINT FK_Reserva_CierreEventual
        FOREIGN KEY (IdCierreEventual) REFERENCES dbo.CierreEventual (IdCierreEventual),
    CONSTRAINT CK_Reserva_CantidadPersonas CHECK (CantidadPersonas > 0)
);
GO

CREATE UNIQUE INDEX UQ_Reserva_Codigo ON dbo.Reserva (CodigoReserva) WHERE CodigoReserva IS NOT NULL;
GO

/* ------------------------------------------------------------
   Entidad: ReservaMesa (relacion N*N Reserva-Mesa)
   Una reserva usa 1 mesa (caso normal) o 2 mesas adyacentes
   combinadas (grupo que no cabe en una sola mesa). Es la unica
   fuente de verdad para "que mesa(s) tiene esta reserva" -- no
   existe una columna IdMesa en Reserva.
   ------------------------------------------------------------ */
CREATE TABLE dbo.ReservaMesa (
    IdReserva  INT NOT NULL,
    IdMesa     INT NOT NULL,
    CONSTRAINT PK_ReservaMesa PRIMARY KEY (IdReserva, IdMesa),
    CONSTRAINT FK_ReservaMesa_Reserva
        FOREIGN KEY (IdReserva) REFERENCES dbo.Reserva (IdReserva),
    CONSTRAINT FK_ReservaMesa_Mesa
        FOREIGN KEY (IdMesa) REFERENCES dbo.Mesa (IdMesa)
);
GO

/* ------------------------------------------------------------
   Entidad: Notificacion
   ------------------------------------------------------------ */
CREATE TABLE dbo.Notificacion (
    IdNotificacion    INT IDENTITY(1,1) NOT NULL,
    IdReserva         INT           NOT NULL,
    TipoNotificacion  NVARCHAR(30)  NOT NULL, -- Confirmacion / Cancelacion / Recordatorio
    Canal             NVARCHAR(20)  NOT NULL, -- Email / SMS
    Destinatario      NVARCHAR(120) NOT NULL,
    Mensaje           NVARCHAR(500) NULL,
    FechaCreacion     DATETIME2     NOT NULL DEFAULT SYSDATETIME(),
    FechaEnvio        DATETIME2     NULL,
    EstadoEnvio       NVARCHAR(20)  NOT NULL DEFAULT 'Pendiente', -- Pendiente/Enviado/Fallido
    DetalleError      NVARCHAR(300) NULL,
    CONSTRAINT PK_Notificacion PRIMARY KEY (IdNotificacion),
    CONSTRAINT FK_Notificacion_Reserva
        FOREIGN KEY (IdReserva) REFERENCES dbo.Reserva (IdReserva)
);
GO

/* ------------------------------------------------------------
   Entidad: HistorialCierre (HU-CFG-004)
   Log de auditoria de acciones sobre cierres fijos y
   eventuales. Independiente de CierreFijo/CierreEventual para
   que la accion "Eliminado" quede registrada aun despues de
   borrar la fila de CierreFijo.
   ------------------------------------------------------------ */
CREATE TABLE dbo.HistorialCierre (
    IdHistorialCierre INT IDENTITY(1,1) NOT NULL,
    TipoCierre         NVARCHAR(10)  NOT NULL, -- 'Fijo' / 'Eventual'
    Accion              NVARCHAR(20)  NOT NULL, -- 'Registrado' / 'Eliminado'
    Fecha               DATETIME2     NOT NULL DEFAULT SYSDATETIME(), -- fecha/hora en que se realizo la accion
    IdUsuario           INT           NOT NULL, -- administrador responsable
    Motivo              NVARCHAR(300) NULL, -- aplica principalmente a cierres eventuales
    DiaSemana           TINYINT       NULL, -- aplica si TipoCierre = 'Fijo'
    FechaCierre         DATE          NULL, -- aplica si TipoCierre = 'Eventual'
    IdCierreEventual    INT           NULL, -- referencia opcional, solo para 'Eventual'
    CONSTRAINT PK_HistorialCierre PRIMARY KEY (IdHistorialCierre),
    CONSTRAINT CK_HistorialCierre_Tipo CHECK (TipoCierre IN ('Fijo', 'Eventual')),
    CONSTRAINT CK_HistorialCierre_Accion CHECK (Accion IN ('Registrado', 'Eliminado')),
    CONSTRAINT FK_HistorialCierre_Usuario
        FOREIGN KEY (IdUsuario) REFERENCES dbo.Usuario (IdUsuario),
    CONSTRAINT FK_HistorialCierre_CierreEventual
        FOREIGN KEY (IdCierreEventual) REFERENCES dbo.CierreEventual (IdCierreEventual)
);
GO

/* ------------------------------------------------------------
   Entidad: ConfiguracionSistema (HU-CFG-001)
   Tabla clave/valor generica. Hoy solo se usa para el umbral
   de confirmacion automatica, pero queda lista para futuros
   parametros sin requerir cambios de esquema.
   ------------------------------------------------------------ */
CREATE TABLE dbo.ConfiguracionSistema (
    Clave                  NVARCHAR(50)  NOT NULL,
    Valor                  NVARCHAR(200) NOT NULL,
    Etiqueta               NVARCHAR(150) NULL, -- nombre amigable para la pantalla de Parametros; si es NULL se muestra la Clave
    Descripcion            NVARCHAR(300) NULL, -- que almacena y para que se usa, mostrado como texto de ayuda bajo el input
    FechaModificacion      DATETIME2     NOT NULL DEFAULT SYSDATETIME(),
    IdUsuarioModificacion  INT           NULL,
    CONSTRAINT PK_ConfiguracionSistema PRIMARY KEY (Clave),
    CONSTRAINT FK_ConfiguracionSistema_Usuario
        FOREIGN KEY (IdUsuarioModificacion) REFERENCES dbo.Usuario (IdUsuario)
);
GO

/* ------------------------------------------------------------
   Entidad: TokenRecuperacionContrasena (HU-AUT-003)
   ------------------------------------------------------------ */
CREATE TABLE dbo.TokenRecuperacionContrasena (
    IdToken           INT IDENTITY(1,1) NOT NULL,
    IdUsuario         INT           NOT NULL,
    TokenHash         NVARCHAR(255) NOT NULL, -- nunca se guarda el token en texto plano
    FechaCreacion     DATETIME2     NOT NULL DEFAULT SYSDATETIME(),
    FechaExpiracion   DATETIME2     NOT NULL,
    Utilizado         BIT           NOT NULL DEFAULT 0,
    FechaUtilizado     DATETIME2     NULL,
    CONSTRAINT PK_TokenRecuperacionContrasena PRIMARY KEY (IdToken),
    CONSTRAINT UQ_TokenRecuperacion_Hash UNIQUE (TokenHash),
    CONSTRAINT FK_TokenRecuperacion_Usuario
        FOREIGN KEY (IdUsuario) REFERENCES dbo.Usuario (IdUsuario)
);
GO

/* ------------------------------------------------------------
   Entidad: Venta (HU-CON-002 consumo en mesa / HU-CON-003 takeout)
   Una venta de consumo es la cuenta de la mesa: nace Abierta con el
   primer pedido, suma pedidos mientras la mesa esta ocupada y pasa a
   Cobrada al cobrar. La venta para llevar nace Cobrada. Anulada
   (HU-CON-006) conserva sus datos de cobro. Solo las ventas Cobradas
   son ingreso: los reportes filtran Estado = 'Cobrada'.
   - IdReserva NOT NULL solo para TipoVenta = 'Consumo'; una sola
     venta por reserva (UQ_Venta_Reserva).
   - Total = suma de las lineas activas; lo recalcula el servicio.
   - FechaVenta = apertura de la cuenta; FechaCobro = cobro.
   - IdMetodoPago solo puede faltar si Total = 0 (cierre sin
     consumo) o si la cuenta sigue Abierta.
   - RowVersion: concurrencia; cobrar con una cuenta que cambio
     falla en lugar de cobrar un total desactualizado.
   ------------------------------------------------------------ */
CREATE TABLE dbo.Venta (
    IdVenta            INT IDENTITY(1,1) NOT NULL,
    TipoVenta          NVARCHAR(20)   NOT NULL, -- 'Consumo' / 'Takeout'
    Estado             NVARCHAR(10)   NOT NULL, -- 'Abierta' / 'Cobrada' / 'Anulada' / 'Abandonada'
    IdReserva          INT            NULL,
    IdMetodoPago       INT            NULL,
    Subtotal           DECIMAL(10,2)  NULL,
    TasaIvaAplicada    DECIMAL(5,2)   NULL,
    ImporteIva         DECIMAL(10,2)  NULL,
    Total              DECIMAL(10,2)  NOT NULL DEFAULT 0,
    IdUsuarioRegistro  INT            NOT NULL, -- quien abrio la cuenta o registro la venta
    FechaVenta         DATETIME2      NOT NULL DEFAULT SYSDATETIME(), -- apertura
    FechaCobro         DATETIME2      NULL,
    IdUsuarioCobro     INT            NULL,
    MotivoAnulacion    NVARCHAR(300)  NULL,
    FechaAnulacion     DATETIME2      NULL,
    IdUsuarioAnulacion INT            NULL,
    RowVersion         ROWVERSION     NOT NULL,
    CONSTRAINT PK_Venta PRIMARY KEY (IdVenta),
    CONSTRAINT CK_Venta_Tipo CHECK (TipoVenta IN ('Consumo', 'Takeout')),
    CONSTRAINT CK_Venta_Estado CHECK (Estado IN ('Abierta', 'Cobrada', 'Anulada', 'Abandonada')),
    CONSTRAINT CK_Venta_Total CHECK (Total >= 0),
    CONSTRAINT CK_Venta_TipoReserva CHECK (
        (TipoVenta = 'Consumo'  AND IdReserva IS NOT NULL) OR
        (TipoVenta = 'Takeout'  AND IdReserva IS NULL)
    ),
    CONSTRAINT CK_Venta_Abierta CHECK (
        Estado <> 'Abierta' OR
        (TipoVenta = 'Consumo' AND IdMetodoPago IS NULL AND FechaCobro IS NULL AND IdUsuarioCobro IS NULL)
    ),
    CONSTRAINT CK_Venta_Abandonada CHECK (
        Estado <> 'Abandonada' OR
        (TipoVenta = 'Consumo' AND IdMetodoPago IS NULL AND FechaCobro IS NULL AND IdUsuarioCobro IS NULL)
    ),
    CONSTRAINT CK_Venta_Cobro CHECK (
        Estado IN ('Abierta', 'Abandonada') OR
        (FechaCobro IS NOT NULL AND IdUsuarioCobro IS NOT NULL AND (Total = 0 OR IdMetodoPago IS NOT NULL))
    ),
    CONSTRAINT CK_Venta_Anulacion CHECK (
        (Estado IN ('Anulada', 'Abandonada') AND MotivoAnulacion IS NOT NULL AND FechaAnulacion IS NOT NULL AND IdUsuarioAnulacion IS NOT NULL) OR
        (Estado NOT IN ('Anulada', 'Abandonada') AND MotivoAnulacion IS NULL AND FechaAnulacion IS NULL AND IdUsuarioAnulacion IS NULL)
    ),
    CONSTRAINT FK_Venta_Reserva
        FOREIGN KEY (IdReserva) REFERENCES dbo.Reserva (IdReserva),
    CONSTRAINT FK_Venta_MetodoPago
        FOREIGN KEY (IdMetodoPago) REFERENCES dbo.MetodoPago (IdMetodoPago),
    CONSTRAINT FK_Venta_Usuario
        FOREIGN KEY (IdUsuarioRegistro) REFERENCES dbo.Usuario (IdUsuario),
    CONSTRAINT FK_Venta_UsuarioCobro
        FOREIGN KEY (IdUsuarioCobro) REFERENCES dbo.Usuario (IdUsuario),
    CONSTRAINT FK_Venta_UsuarioAnulacion
        FOREIGN KEY (IdUsuarioAnulacion) REFERENCES dbo.Usuario (IdUsuario)
);
GO

/* ------------------------------------------------------------
   Entidad: PedidoVenta (HU-CON-002)
   Una ronda de pedido dentro de una cuenta: quien lo registro,
   cuando y una clave de idempotencia (GUID generado por la
   pantalla) para que un doble clic o un reintento no duplique
   las lineas. UQ (IdPedido, IdVenta) permite que DetalleVenta
   apunte a ambos y la base garantice que linea y pedido son de
   la misma cuenta.
   ------------------------------------------------------------ */
CREATE TABLE dbo.PedidoVenta (
    IdPedido          INT IDENTITY(1,1) NOT NULL,
    IdVenta           INT              NOT NULL,
    IdUsuario         INT              NOT NULL, -- administrador que registro el pedido
    Fecha             DATETIME2        NOT NULL CONSTRAINT DF_PedidoVenta_Fecha DEFAULT SYSDATETIME(),
    ClaveIdempotencia UNIQUEIDENTIFIER NULL,
    Nota              NVARCHAR(200)    NULL,
    CONSTRAINT PK_PedidoVenta PRIMARY KEY (IdPedido),
    CONSTRAINT UQ_PedidoVenta_Pedido_Venta UNIQUE (IdPedido, IdVenta),
    CONSTRAINT FK_PedidoVenta_Venta
        FOREIGN KEY (IdVenta) REFERENCES dbo.Venta (IdVenta),
    CONSTRAINT FK_PedidoVenta_Usuario
        FOREIGN KEY (IdUsuario) REFERENCES dbo.Usuario (IdUsuario)
);
GO

/* ------------------------------------------------------------
   Entidad: DetalleVenta
   PrecioUnitario es una copia (snapshot) del precio de
   Producto al momento de agregar el pedido: si el precio del
   catalogo cambia despues, las ventas no se alteran.
   Las lineas no se unen por producto (cada pedido conserva las
   suyas). Quitar una linea de una cuenta abierta la marca
   Anulado (con quien y cuando) en lugar de borrarla.
   ------------------------------------------------------------ */
CREATE TABLE dbo.DetalleVenta (
    IdDetalleVenta  INT IDENTITY(1,1) NOT NULL,
    IdVenta         INT           NOT NULL,
    IdPedido        INT           NOT NULL,
    IdProducto      INT           NOT NULL,
    Cantidad        INT           NOT NULL,
    PrecioUnitario  DECIMAL(10,2) NOT NULL, -- precio historico, independiente de Producto.Precio
    Subtotal        AS (Cantidad * PrecioUnitario) PERSISTED,
    Anulado         BIT           NOT NULL CONSTRAINT DF_DetalleVenta_Anulado DEFAULT 0,
    MotivoAnulacion NVARCHAR(200) NULL,
    FechaAnulacion  DATETIME2     NULL,
    IdUsuarioAnulacion INT        NULL,
    CONSTRAINT PK_DetalleVenta PRIMARY KEY (IdDetalleVenta),
    CONSTRAINT CK_DetalleVenta_Cantidad CHECK (Cantidad > 0),
    CONSTRAINT CK_DetalleVenta_Precio CHECK (PrecioUnitario >= 0),
    CONSTRAINT CK_DetalleVenta_Anulacion CHECK (
        (Anulado = 1 AND FechaAnulacion IS NOT NULL AND IdUsuarioAnulacion IS NOT NULL) OR
        (Anulado = 0 AND MotivoAnulacion IS NULL AND FechaAnulacion IS NULL AND IdUsuarioAnulacion IS NULL)
    ),
    CONSTRAINT FK_DetalleVenta_Venta
        FOREIGN KEY (IdVenta) REFERENCES dbo.Venta (IdVenta),
    CONSTRAINT FK_DetalleVenta_Pedido
        FOREIGN KEY (IdPedido, IdVenta) REFERENCES dbo.PedidoVenta (IdPedido, IdVenta),
    CONSTRAINT FK_DetalleVenta_Producto
        FOREIGN KEY (IdProducto) REFERENCES dbo.Producto (IdProducto),
    CONSTRAINT FK_DetalleVenta_UsuarioAnulacion
        FOREIGN KEY (IdUsuarioAnulacion) REFERENCES dbo.Usuario (IdUsuario)
);
GO

/* ------------------------------------------------------------
   Indices de apoyo para las consultas mas frecuentes
   (calendario de disponibilidad, vista operativa diaria,
   busqueda por codigo, reportes)
   ------------------------------------------------------------ */
CREATE INDEX IX_Reserva_FechaHora ON dbo.Reserva (FechaReserva, HoraReserva);
CREATE INDEX IX_ReservaMesa_Mesa ON dbo.ReservaMesa (IdMesa);
CREATE INDEX IX_Notificacion_Reserva ON dbo.Notificacion (IdReserva);
CREATE INDEX IX_Venta_Fecha ON dbo.Venta (FechaVenta);
CREATE INDEX IX_Venta_Tipo ON dbo.Venta (TipoVenta);
CREATE INDEX IX_DetalleVenta_Venta ON dbo.DetalleVenta (IdVenta);
CREATE INDEX IX_DetalleVenta_Producto ON dbo.DetalleVenta (IdProducto);
CREATE UNIQUE INDEX UQ_Venta_Reserva ON dbo.Venta (IdReserva) WHERE IdReserva IS NOT NULL;
CREATE INDEX IX_Venta_Cobrada_Fecha ON dbo.Venta (FechaCobro) INCLUDE (Total, TipoVenta, IdMetodoPago) WHERE Estado = 'Cobrada';
CREATE UNIQUE INDEX UQ_PedidoVenta_Clave ON dbo.PedidoVenta (ClaveIdempotencia) WHERE ClaveIdempotencia IS NOT NULL;
CREATE INDEX IX_PedidoVenta_Venta ON dbo.PedidoVenta (IdVenta);
CREATE INDEX IX_DetalleVenta_Pedido ON dbo.DetalleVenta (IdPedido);
CREATE INDEX IX_DetalleVenta_Venta_Activo ON dbo.DetalleVenta (IdVenta) INCLUDE (Cantidad, Subtotal) WHERE Anulado = 0;
CREATE INDEX IX_HistorialCierre_Fecha ON dbo.HistorialCierre (Fecha);
CREATE INDEX IX_HistorialCierre_Tipo ON dbo.HistorialCierre (TipoCierre);
CREATE INDEX IX_HistorialCierre_Usuario ON dbo.HistorialCierre (IdUsuario);
CREATE INDEX IX_CategoriaProducto_Orden ON dbo.CategoriaProducto (Orden);
CREATE INDEX IX_Producto_Categoria ON dbo.Producto (IdCategoria);
CREATE INDEX IX_HistorialCatalogo_Fecha ON dbo.HistorialCatalogo (Fecha DESC);
CREATE INDEX IX_HistorialCatalogo_Tipo ON dbo.HistorialCatalogo (TipoElemento, Fecha DESC);
CREATE INDEX IX_HistorialCatalogo_Usuario ON dbo.HistorialCatalogo (IdUsuario);
CREATE INDEX IX_HistorialCatalogo_Producto ON dbo.HistorialCatalogo (IdProducto, Fecha DESC) WHERE IdProducto IS NOT NULL;
CREATE INDEX IX_HistorialCatalogo_Categoria ON dbo.HistorialCatalogo (IdCategoria, Fecha DESC) WHERE IdCategoria IS NOT NULL;
CREATE INDEX IX_HistorialUsuario_Fecha ON dbo.HistorialUsuario (Fecha DESC, IdHistorialUsuario DESC);
CREATE INDEX IX_HistorialUsuario_Afectado ON dbo.HistorialUsuario (IdUsuarioAfectado);
CREATE INDEX IX_HistorialUsuario_Usuario ON dbo.HistorialUsuario (IdUsuario);
CREATE INDEX IX_HistorialHorarioOperacion_Fecha ON dbo.HistorialHorarioOperacion (Fecha DESC, IdHistorialHorarioOperacion DESC);
CREATE INDEX IX_HistorialHorarioOperacion_Dia_Fecha ON dbo.HistorialHorarioOperacion (DiaSemana, Fecha DESC);
CREATE INDEX IX_HistorialHorarioOperacion_Usuario_Fecha ON dbo.HistorialHorarioOperacion (IdUsuario, Fecha DESC);
CREATE INDEX IX_HistorialHorarioOperacion_Operacion ON dbo.HistorialHorarioOperacion (IdOperacion, Fecha DESC);
CREATE INDEX IX_HistorialMetodoPago_Fecha ON dbo.HistorialMetodoPago (Fecha DESC, IdHistorialMetodoPago DESC);
CREATE INDEX IX_HistorialMetodoPago_Metodo_Fecha ON dbo.HistorialMetodoPago (IdMetodoPago, Fecha DESC);
CREATE INDEX IX_HistorialMetodoPago_Usuario_Fecha ON dbo.HistorialMetodoPago (IdUsuario, Fecha DESC);
CREATE INDEX IX_HistorialMetodoPago_Accion_Fecha ON dbo.HistorialMetodoPago (Accion, Fecha DESC);
GO

/* ------------------------------------------------------------
   Cliente centinela para walk-ins (HU-OPE-004): nunca una persona
   real. No eliminar; si se agrega borrado de clientes, excluirlo.
   ------------------------------------------------------------ */
INSERT INTO dbo.Cliente (Nombre, Apellido, Telefono) VALUES
    ('Walk-in', 'Sin reserva', '00000000');
GO

/* ------------------------------------------------------------
   Datos base del catalogo de estados (segun alcance aprobado).
   Ya no se hardcodea "mas de 4 personas": el umbral vive en
   ConfiguracionSistema (HU-CFG-001).
   ------------------------------------------------------------ */
INSERT INTO dbo.EstadoReserva (Nombre, Descripcion) VALUES
    ('Pendiente',  'Reserva registrada, en espera de revision administrativa por superar el umbral configurado'),
    ('Confirmada', 'Reserva confirmada, con mesa asignada'),
    ('Cancelada',  'Reserva cancelada por el cliente, el administrador o un cierre administrativo'),
    ('Finalizada', 'Cliente atendido, reserva completada'),
    ('No Show',    'Cliente no se presento en el horario reservado');
GO

/* ------------------------------------------------------------
   Datos de prueba: mesas, con la misma distribucion (capacidad y
   posicion en el canvas del editor visual) que la base de
   desarrollo. Todas inician 'Disponible'.
   ------------------------------------------------------------ */
INSERT INTO dbo.Mesa (NumeroMesa, Capacidad, Estado, PosX, PosY) VALUES
    (1, 2, 'Disponible', 395, 256),
    (2, 2, 'Disponible', 230, 352),
    (3, 4, 'Disponible', 383,  80),
    (4, 4, 'Disponible', 623, 166),
    (5, 9, 'Disponible', 952, 342);
GO

/* ------------------------------------------------------------
   Datos base: metodos de pago (HU-CON-002 / HU-CON-003 / HU-REP-003)
   ------------------------------------------------------------ */
INSERT INTO dbo.MetodoPago (Nombre) VALUES
    ('Efectivo'),
    ('Tarjeta'),
    ('SINPE');
GO

/* ------------------------------------------------------------
   Datos base: categorias iniciales del menu (HU-CON-001).
   Luego cualquier administrador las gestiona desde la
   aplicacion. El menu de prueba completo (productos e
   historial) esta en alter_database-3.sql, seccion opcional de
   datos de prueba.
   ------------------------------------------------------------ */
INSERT INTO dbo.CategoriaProducto (Nombre, Orden) VALUES
    ('Entradas', 1),
    ('Platos fuertes', 2),
    ('Postres', 3),
    ('Bebidas', 4),
    ('Cervezas y licores', 5);
GO



    -- 6.2 Productos (menu costarricense, precios en colones). Disponible = 0 en los marcados como deshabilitados.
    INSERT INTO dbo.Producto (Nombre, IdCategoria, Precio, Disponible)
    SELECT v.Nombre, c.IdCategoria, v.Precio, v.Disponible
    FROM (VALUES
        (1, N'Ceviche de pescado', N'Entradas', 4500, 1),
        (2, N'Patacones con frijoles molidos', N'Entradas', 3200, 1),
        (3, N'Sopa de mondongo', N'Entradas', 3800, 0),
        (4, N'Casado con pollo', N'Platos fuertes', 5500, 1),
        (5, N'Casado con bistec encebollado', N'Platos fuertes', 6500, 1),
        (6, N'Arroz con pollo', N'Platos fuertes', 4800, 1),
        (7, N'Tres leches', N'Postres', 2800, 1),
        (8, N'Flan de coco', N'Postres', 2600, 0),
        (9, N'Fresco natural de mora', N'Bebidas', 1800, 1),
        (10, N'Café chorreado', N'Bebidas', 1500, 1),
        (11, N'Copa de vino tinto', N'Cervezas y licores', 4200, 1),
        (12, N'Cerveza Imperial', N'Cervezas y licores', 1800, 1),
        (13, N'Cerveza Pilsen', N'Cervezas y licores', 1800, 1),
        (14, N'Cerveza Bavaria Gold', N'Cervezas y licores', 2000, 1),
        (15, N'Trago de guaro Cacique', N'Cervezas y licores', 1500, 0),
        (16, N'Chifrijo', N'Entradas', 4800, 1),
        (17, N'Yuca frita con chicharrón', N'Entradas', 3800, 1),
        (18, N'Empanada de queso', N'Entradas', 1500, 1),
        (19, N'Sopa negra', N'Entradas', 3200, 1),
        (20, N'Gallo pinto con huevo', N'Platos fuertes', 3200, 1),
        (21, N'Olla de carne', N'Platos fuertes', 5800, 1),
        (22, N'Casado con pescado', N'Platos fuertes', 6200, 1),
        (23, N'Arroz con camarones', N'Platos fuertes', 8500, 1),
        (24, N'Chuleta de cerdo', N'Platos fuertes', 5800, 1),
        (25, N'Picadillo de papa', N'Platos fuertes', 3500, 1),
        (26, N'Arroz con leche', N'Postres', 2200, 1),
        (27, N'Cajeta de coco', N'Postres', 1200, 1),
        (28, N'Queque seco', N'Postres', 1800, 1),
        (29, N'Capuchino', N'Bebidas', 2400, 1),
        (30, N'Shot de espresso', N'Bebidas', 1000, 1),
        (31, N'Agua de pipa', N'Bebidas', 2500, 1),
        (32, N'Shot de guaro Cacique', N'Cervezas y licores', 1500, 1),
        (33, N'Shot de tequila', N'Cervezas y licores', 2500, 1),
        (34, N'Shot de ron Centenario', N'Cervezas y licores', 2500, 1),
        (35, N'Shot de whisky', N'Cervezas y licores', 3000, 1),
        (36, N'Shot de vodka', N'Cervezas y licores', 2500, 1),
        (37, N'Cerveza Rock Ice', N'Cervezas y licores', 2000, 1)
    ) AS v(N, Nombre, Categoria, Precio, Disponible)
    JOIN dbo.CategoriaProducto c ON c.Nombre = v.Categoria
    WHERE NOT EXISTS (SELECT 1 FROM dbo.Producto p WHERE p.Nombre = v.Nombre)
    ORDER BY v.N;

/* ------------------------------------------------------------
   Datos base: parametros de ConfiguracionSistema.
   IdUsuarioModificacion queda NULL porque estos valores
   iniciales no fueron modificados por ningun administrador.

   - UmbralConfirmacionAutomatica (HU-CFG-001): 4 personas.
   - DuracionReservaMinutos (HU-CFG-006): duracion estimada de
     un turno/reserva, antes hardcodeada en el codigo. Se usa
     para detectar solapamiento entre reservas de una misma
     mesa y para el calculo de disponibilidad del calendario.
   - VentanaAlertaReservaProximaMinutos: ventana de bloqueo
     para asignacion de walk-ins -- no se sienta a un cliente
     sin reserva en una mesa cuya proxima reserva confirmada
     esta a punto de llegar. Independiente de
     DuracionReservaMinutos (deliberadamente mas corta).
   - AnticipacionRecordatorioHoras (HU-CFG-006 / HU-NOT-003):
     cuantas horas antes de la reserva se envia el recordatorio
     automatico al cliente.
   - IntervaloCalendarioDisponibilidadMinutos (HU-RES-002): cada
     cuantos minutos se ofrece un horario de llegada seleccionable
     en el calendario de disponibilidad (antes hardcodeado en 30
     minutos en el codigo).
   - ToleranciaCobroMinutos (HU-CON-002): minutos de tolerancia
     despues de terminar el tiempo de uso de la mesa
     (DuracionReservaMinutos) antes de marcar una cuenta abierta
     como antigua, es decir "Por cobrar" (ver alter_database-6.sql).
   ------------------------------------------------------------ */
INSERT INTO dbo.ConfiguracionSistema (Clave, Valor, Etiqueta, Descripcion) VALUES
    ('TasaIva', '13', N'IVA (%)', N'Porcentaje de IVA aplicado a las ventas nuevas. Entre 0 y 100, con hasta dos decimales.'),
    ('UmbralConfirmacionAutomatica', '4',
        'Umbral de confirmación automática',
        'Cantidad de personas a partir de la cual una reserva nueva queda Pendiente de revisión en vez de confirmarse sola.'),
    ('DuracionReservaMinutos', '90',
        'Duración de reserva (minutos)',
        'Tiempo estimado que ocupa una reserva en su mesa. Se usa para detectar solapamiento entre reservas y para el cálculo de disponibilidad del calendario.'),
    ('VentanaAlertaReservaProximaMinutos', '30',
        'Ventana de alerta de reserva próxima (minutos)',
        'Minutos antes de una reserva confirmada en los que la mesa deja de poder asignarse a un walk-in sin reserva. Independiente de la duración de reserva.'),
    ('AnticipacionRecordatorioHoras', '24',
        'Anticipación del recordatorio (horas)',
        'Horas antes de la reserva en que se envía el recordatorio automático al cliente.'),
    ('IntervaloCalendarioDisponibilidadMinutos', '30',
        'Intervalo del calendario de disponibilidad (minutos)',
        'Cada cuántos minutos se muestra un horario de llegada seleccionable en el calendario de disponibilidad.'),
    ('ToleranciaCobroMinutos', '30',
        'Tolerancia para cobrar (minutos)',
        'Minutos que se esperan después de terminar el tiempo de uso de la mesa (duración de reserva) antes de marcar la cuenta abierta como «Por cobrar». Con 0 se marca justo al terminar el turno. Ej.: con turno de 90 min y tolerancia de 30, se marca a las 2 h de haberse sentado el cliente.');
GO


/* ------------------------------------------------------------
   Datos base: primera cuenta de Administrador
   (HU-AUT-006 - bootstrap). Se crea por script porque ningun
   administrador puede existir todavia para crearla desde el
   sistema.
 
   IMPORTANTE: Contransena de prueba es 'Test@123' es un marcador, NO una
   contrasena en texto plano ni un hash valido. Antes de usar
   esta cuenta, la aplicacion debe generar un hash real (ej.
   bcrypt) para una contrasena definida por el equipo y
   reemplazar este valor -- nunca ejecutar este INSERT en un
   ambiente real sin hacerlo primero.
   ------------------------------------------------------------ */
INSERT INTO dbo.Usuario (NombreUsuario, NombreCompleto, CorreoElectronico, ContrasenaHash, Rol) VALUES
    ('admin', 'Administrador', 'admin@miradormontecarlo.com', '$2a$11$uq75mtIS2h2j4frwtVXWqehailPBy18igZljAHV0FKwDgWNHsmp0W', 'Administrador');
GO
