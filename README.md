# Descarte

App de iPhone para limpiar la fototeca deslizando: **izquierda borra, derecha conserva**.

<p>
  <img src="docs/inicio.jpg" width="240" alt="Inicio: los meses como tiras de película">
  <img src="docs/conservar.jpg" width="240" alt="Una foto deslizada a la derecha con un círculo azul">
  <img src="docs/para-borrar.jpg" width="240" alt="Fotos marcadas con una cruz roja, listas para borrar">
</p>

- Revisás todo, solo las capturas de pantalla, o mes por mes. Podés cortar y seguir después.
- Deslizar no borra: aparta la foto en "Para borrar". Ahí la podés rescatar antes de confirmar.
- Al confirmar, iOS pide su propia confirmación y las fotos pasan al álbum Eliminado, donde quedan unos 30 días.
- Las fotos no salen del teléfono. No hay servidor, cuentas ni dependencias.

## Instalarla en tu iPhone

Hace falta un Mac con Xcode 16 o posterior y un iPhone con iOS 17 o posterior.

1. Abrí `Descarte.xcodeproj`.
2. En el target **Descarte**, pestaña **Signing & Capabilities**, elegí tu equipo (sirve un Apple ID gratuito). Si el identificador `com.gameenx.descarte` no está disponible, cambialo por uno tuyo.
3. Conectá el iPhone, elegilo como destino y apretá **Run**.

Con un Apple ID gratuito, la instalación vence a los 7 días y hay que repetir el paso 3.

## Código

| Carpeta | Contenido |
| --- | --- |
| `Descarte/Model` | Acceso a la fototeca, decisiones guardadas, carga de imágenes |
| `Descarte/Views` | Pantallas |
| `Descarte/Design` | Colores, tipografía y marcas de lápiz |
| `DescarteUITests` | Recorrido completo: deslizar, deshacer, rescatar, borrar |

La prueba borra una foto: correla en un simulador recién creado. GitHub Actions lo hace en cada push y guarda capturas de pantalla.
