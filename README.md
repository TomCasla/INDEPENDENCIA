# INDEPENDENCIA

Juegazo: batallas por turnos en 3D en las guerras de independencia sudamericanas. Hecho con Godot 4.8.

Tiene el menú principal, la batalla del valle 7 contra 7, la campaña beta del norte, la batalla personalizada y Cómo jugar.

Cómo jugar tiene una batalla guiada de unos 3 turnos, que enseña paso a paso con una flecha, y once páginas con imágenes que explican la campaña.

En Batalla personalizada se arman los dos ejércitos (hasta 10 unidades por lado, con su regimiento y sus hombres) y se elige el campo o la ciudad, la hora, el clima (soleado, lluvia o nieve) y la dificultad. No hay plata ni consecuencias, y se acuerda de lo último que se armó.

La campaña abre con la historia: la retirada de Sipe-Sipe (noviembre de 1815), la orden de Buenos Aires de no combatir, la batalla del valle y el castigo. Después arranca en Jujuy, con los 30 hombres leales y 20 pesos. Se viaja entre las ciudades y pueblos patriotas del norte, se pelean escaramuzas, se recluta y se consigue jefe al presentarse con 50 hombres ante Güemes o Belgrano. El mapa muestra solo la zona de la campaña; lo que no se juega se pierde en el fondo. Desde los lugares con realistas cerca se puede ir de expedición a buscar pelea. Al presentarse, el general explica su oferta, que se puede aceptar o pensar: Güemes da 450 pesos y 20 jinetes, y Belgrano, 600 pesos y 30 infantes, con el grado de capitán: hasta 170 hombres en 8 unidades, con caballería y cañones, y expediciones a territorio realista. Cada contrato pide 3 victorias contra 80 hombres o más en 120 días y da un ascenso: mayor, teniente coronel y coronel. Los realistas sitian los lugares de frontera: se los puede reforzar, socorrer y defender. También se pueden conquistar Tupiza, Tarija y Potosí, y los pueblos chicos del camino. Cada tanto Güemes o Belgrano atacan un pueblo del rey, y se puede ir con ellos.

Cada unidad tiene una categoría: milicia, enlistados, profesionales o élite. Se empieza con milicia. Las batallas les dan experiencia, y con la experiencia y plata se las asciende en «Tu tropa»; también se recluta gente ya formada, mucho más cara. Los que caen se llevan su experiencia y los novatos bajan el promedio de la unidad. Los rivales también tienen categorías: los ejércitos son mezclados y solo los de los jefes principales del rey traen algo de élite. La unidad del general también asciende, desde enlistados, y si va a pie sube a las azoteas. Con 80 hombres en pie o más (`RESPETO`), los bandidos no piden peaje: se los caza o se los deja ir. En la batalla, dos unidades iguales que estén pegadas se pueden unir hasta sumar 50 hombres.

El general del jugador aprende cinco habilidades con la experiencia de sus combates. Dos valen siempre (el séquito a caballo y la voz de mando) y tres son órdenes que se dan en la batalla. Con cada ascenso, los realistas mandan un 10 % más de gente en su territorio.

La campaña se divide en tres capítulos, que se eligen y se leen en «Nueva campaña»: el norte, el cruce de los Andes y la liberación del Perú. Solo el primero se puede jugar. Se cierra cuando Tupiza y Potosí son patriotas a la vez (`OBJETIVO`, en `scripts/campania.gd`), con el llamado de San Martín; después se puede guardar, seguir en el norte o empezar otra.

Nueve momentos de la campaña se pueden jugar a mano, siempre optativos y con «Resolver solo»: el duelo, la persecución, fuego a la orden, la retirada, el golpe de mano, el fuego de guardia, entrar a espiar una ciudad, apuntar los cañones y el truco. Están en `minijuegos/`; cuándo aparecen y qué dejan está en `scripts/aventuras.gd`. `minijuegos/menu.tscn` los abre sueltos.

En una ciudad se pelea 15 rondas como mucho. El que ataca gana si pisa una de las dos entradas del fondo o si derrota a todos; el que defiende, si aguanta. Las casas dan altura y reparo, las barricadas frenan, y los cañones rompen las dos cosas.

## Jugar

- **Con el .exe:** abrir `Independencia.exe`. No se instala nada.
- **Con Godot 4.8:** importar esta carpeta (`project.godot`) y apretar F5.

## Ajustar

- `scripts/reglas.gd`: hombres, tiro, choque, defensa, alcance, terreno, moral y mapa. Los valores están arriba de todo. `FRENTE` es cuántas veces los hombres de la otra unidad entran a pelear, y `RESPUESTA_SEGUIDA`, cuánto contesta una unidad por cada ataque que ya recibió en el turno: son los que equilibran grandes contra chicas.
- `scripts/reglas.gd`, `FORMAS` y los `B_` que siguen: las formaciones (línea, columna y cuadro). `formas` dice cuáles tiene cada bando en una pelea. Cuándo las usa el rival está en `scripts/rival.gd` (`CAMBIAR`, `PREPARAR`, `FRENA`), y cómo se acomodan los hombres, en `_lugares` de `scripts/regimiento.gd`.
- `scripts/campania.gd`: lugares, caminos, días, plata, grados, contratos, expediciones, eventos, rivales, cansancio y guardado de la campaña. Los valores están arriba de todo.
- `scripts/campania.gd`, `LUGARES` y `CAMINOS`: los pueblos chicos llevan `aldea` y `sigue` (de qué lugar dependen en una partida de antes de que existieran). Los caminos nuevos van siempre al final, porque las partidas guardadas usan su número; `parte` reparte la chance de que pase algo en un camino cortado por un pueblo.
- `scripts/mapa.gd`: el mapa, sus paneles y los carteles de los viajes. `POR_CAMINO` y `DE_RONDA` dicen a qué paso marcha la tropa.
- `scripts/pueblo.gd`: las ciudades. `ESTILOS` dice qué casas y qué iglesia lleva cada región, `TRAZAS` cómo se reparten alrededor del campo y `VIDA` las huertas y los animales. Los modelos están en `modelos/ciudad.bin`; las formas se cambian en `herramientas/muestra/ciudad.py` y se rehacen con `herramientas/armar_ciudad.py` (precisa el módulo bpy de Blender). Al cambiar una ciudad, rehacer sus fotos: `herramientas/sacar_campos.gd -- ciudad`.
- `scripts/maqueta.gd`: el mapa en 3D (`BORDE` y `ANCHO` dicen cuánto terreno se ve alrededor de los lugares; la cámara se encuadra sola a `LUGARES`): relieve, ríos, caminos, pueblos, banderas, la tropa, árboles y animales. Las casas son las mismas de las batallas de ciudad (`scripts/pueblo.gd`). `CORDILLERA` y `ESTIRA` dicen cuánto se levantan las montañas. Del ejército se ve solo el general con la bandera. Con la opción de detalle apagada no hay sombras, animales ni carretas, y queda un tercio de los árboles.
- `scripts/reglas.gd`, `ESCARAMUZAS` y `BATALLAS`: los campos chicos de la campaña (8 x 7, cuatro por terreno) y los grandes (12 x 11, dos por terreno).
- `scripts/reglas.gd`, `ESCENARIOS`: los diez escenarios con nombre, medianos (10 x 9) y enormes (14 x 13), con ríos, vados, puente, pircas y casas. `DESDE_UNIDADES` y `DESDE_HOMBRES` dicen qué medida toca según la tropa. `Reglas.campos(terreno, medida)` da la lista para elegir.
- Cómo se ve cada terreno y cada hora está en `scripts/escenario.gd` (`PAISAJES` y `HORAS`).
- `scripts/clima.gd`, `CLIMAS`: cómo se ven la lluvia y la nieve (gotas, copos, luz, nubes y bruma). No cambian las reglas. Cuánto llueve o nieva en la campaña según la zona y el mes está en `CLIMAS` de `scripts/campania.gd`: nieva solo en `puna`, que es Potosí (`CON_NIEVE`); en el resto del norte, no.
- `scripts/reglas.gd`, `CIUDADES`: los tableros de las ciudades, con casas, barricadas y entradas.
- `scripts/campania.gd`, desde `PRIMER_SITIO`: cada cuánto hay sitios, tamaño de las columnas, si cae la ciudad, precio de las defensas y premios por conquistar.
- `scripts/categorias.gd`: las categorías de tropa: puntos, experiencia que pide cada una, precios y ascensos. Qué trae cada rival está en `scripts/campania.gd` (`CALIDAD` y `CALIDAD_JEFE`), y los uniformes, en `scripts/cuerpos.gd`.
- Los cuerpos, caballos y cañones están en `modelos/tropa.bin`. Se rehacen con `python herramientas/armar_modelos.py <carpeta de mpfb2> modelos/tropa.bin` (pide el módulo `bpy` de Blender y una copia de github.com/makehumancommunity/mpfb2); las formas están en `herramientas/muestra/`.
- Calidad: «Alta» usa el motor Forward+ (sombras de contacto, resplandor, más pasto) y «Baja», el de compatibilidad. La elección se guarda en `user://calidad.cfg` y vale al reiniciar. Tope de 60 cuadros en `project.godot`.
- `scripts/habilidades.gd`: el árbol del general: costos, experiencia por combate y textos. Los puntos que da cada orden están en `scripts/reglas.gd` (`B_ORDEN`).
- `scripts/personalizada.gd`: batalla personalizada: topes, regimientos de cada bando y pantalla. Al cambiar un campo o cómo se ve, rehacer las fotos de `imagenes/campos/` con `herramientas/sacar_campos.gd`.
- `scripts/rival.gd`: planes, niveles, estilos y formaciones del rival.
- `scripts/menu.gd`: menú principal. La bandera va dibujada sobre el asta del fondo: si se rehace `imagenes/menu.jpg` con otra cámara, hay que acomodarla en `_armar_fondo`.
- `scripts/carga.gd`: el cartel de carga entre escenas: lee la escena en segundo plano y se va cuando la nueva ya se dibujó. Para cambiar de escena: `Carga.ir(get_tree(), escena)`.
- `scripts/partidas.gd`: la pantalla para cargar, guardar y eliminar partidas.
- `scripts/guia.gd`: la batalla guiada: las tropas, los pasos y sus textos.
- `scripts/historia.gd`: los textos de la historia del comienzo y sus finales. Las escenas de `imagenes/historia/` se rehacen con `herramientas/sacar_historia.gd` y el mapa, con `python herramientas/dibujar_ruta.py imagenes`.
- `scripts/capitulos.gd`: la pantalla de nueva campaña, los tres capítulos, sus textos históricos y el cierre del primero. Los mapas de `imagenes/capitulos/` se rehacen con `python herramientas/dibujar_capitulos.py imagenes` y `cierre.webp`, con `herramientas/sacar_historia.gd -- cierre`.
- `scripts/cinematica.gd`: con qué se filman las cinemáticas (planos, desfiles, gente, diálogos); `scripts/escenas.gd`, qué pasa en cada una; `scripts/momentos.gd`, cuándo aparecen en la campaña; `scripts/charlas.gd`, los diálogos y los encuentros en el camino, y `scripts/utileria.gd`, banderas, fuegos, carpas y edificios. Se apagan en las opciones. Los sonidos se rehacen con `python3 herramientas/armar_ambiente.py sonidos`.
- `scripts/paginas.gd`: los textos de las páginas de la campaña. Las imágenes de `imagenes/ayuda/` se rehacen con `herramientas/sacar_paginas.gd`.
- `iconos/juego/`: el ícono del .exe y el de la ventana. Se rehace con `herramientas/sacar_icono.gd` y `python herramientas/armar_icono.py <carpeta> [jinete|general|sol]`. Al cambiar de versión, cambiarla también en `export_presets.cfg` (`file_version` y `product_version`).
- `scripts/interfaz.gd`: paneles, botones, menús y colores. `cartel` es el del medio; `pantalla`, una entera (opciones, partidas, nueva campaña), y `pausar`, la franja de la izquierda. Los íconos están en `iconos/`.
- `scripts/adornos.gd`: marcos, cintas, la barra de fuerzas y las fotos de los carteles. Las imágenes de `imagenes/carteles/` se rehacen con `herramientas/sacar_carteles.gd`; para ponerle una a un cartel: `ui.con("nombre").cartel(...)`.
- `scripts/tropa.gd`: la pantalla «Tu tropa». Las estampas de `imagenes/tropa/` se rehacen con `herramientas/sacar_uniformes.gd` si cambian los uniformes.
- `scripts/cierre.gd`: el final de la batalla (cámara, general, cartel de victoria o derrota). Sus toques de clarín se rehacen con `herramientas/armar_toques.py`.
- `scripts/escenario.gd`: el campo de batalla: lomas (`ALTURA_LOMA`), suelo, río, horizonte, cielo y luces. `_poblar` pone caminos, casas, corrales y animales; `_ladera`, los cerros de El desfiladero y El abra (`cerros` en `ESCENARIOS`: ahí las R son ladera); `ESPECIES`, qué árboles salen en cada terreno. `scripts/naturaleza.gd`: árboles (`FORMAS`), cardones, piedras y pasto. `scripts/rural.gd`: la estancia, el pozo, el palenque, los corrales y los caballos sueltos.
- `scripts/paisaje_rico.gd`: la estética realista de la calidad Alta: cerros, pasto, luz y cielo por terreno y hora. Lo de la tropa está en `cuerpos.gd` (`RICO_*`), lo de los árboles en `naturaleza.gd` y las casas en `figuras.gd` (`CURTIDO`). Con `Opciones.rico = false` se ve como en Baja. Cerros, cielos y ramas se rehacen con `herramientas/armar_realista.py`.
- `scripts/cuerpos.gd`: soldados y caballos con sus uniformes. `scripts/poses.gd`: sus animaciones y muertes (`CUADROS`, `TARDA`). Las manos se cierran sobre lo que indican `gm` y `gi`; `PASO` y `GALOPE` dicen el largo del paso, y `avance()` cuánto camina el cuerpo en una vuelta, para que los pies no patinen. Después de tocar una pose: `herramientas/revisar_posturas.gd` saca primeros planos, y `herramientas/sacar_huesos.gd` con `python herramientas/revisar_choques.py` avisa si un arma entra en el cuerpo o algo baja del piso.
- `scripts/regimiento.gd`: cómo se mueve cada unidad. `ATRASO` es cuánto tarda el último en arrancar, doblar y frenar; `DUELO`, a qué distancia pelean los pares, y `_acomodar` corre a los que quedarían parados sobre un caído. `PIEZA` dice dónde trabaja y qué hace cada artillero; `RETROCEDE`, cuánto recula el cañón.
- `scripts/figuras.gd`: el cañón, las casas, el puente y demás objetos.
- `scripts/efectos.gd`: humo, fogonazos, polvo, tierra, impactos y cráteres. `TOPE_NUBES` limita cuánto humo hay a la vez.
- `scripts/huellas.gd`: pisadas en la nieve y el barro, polvo al marchar y lo que tiran los que huyen. Los topes están arriba de todo.
- Cámara de la batalla: `_mover_camara` en `scripts/batalla.gd`. `_acompañar` la acerca a cargas y cañonazos (opción `seguir`).
- `sonidos/lluvia.ogg` y `viento.ogg` se rehacen con `python3 herramientas/armar_clima.py sonidos`. La niebla de la mañana, solo en Alta, está en `_amanecer` de `scripts/escenario.gd`.
- `imagenes/terreno/`: texturas; se rehacen con `herramientas/armar_texturas.py`.

## Probar y exportar

```
godot --headless --import --path .
godot --headless --path . --script res://pruebas/prueba_reglas.gd -- 40
godot --headless --path . --script res://pruebas/prueba_campania.gd -- 40
godot --headless --path . --script res://pruebas/prueba_formaciones.gd -- 40
godot --path . --script res://pruebas/prueba_formaciones.gd -- pantalla carpeta
godot --headless --path . --script res://pruebas/prueba_asalto.gd
godot --headless --fixed-fps 60 --path . --script res://pruebas/prueba_combate.gd
godot --headless --path . --script res://pruebas/prueba_guerra.gd
godot --headless --path . --script res://pruebas/prueba_habilidades.gd
godot --headless --path . --script res://pruebas/prueba_categorias.gd
godot --path . --script res://pruebas/prueba_unir.gd -- carpeta
godot --path . --script res://pruebas/prueba_general.gd -- carpeta
godot --path . --script res://pruebas/prueba_mapa.gd -- carpeta
godot --path . --script res://pruebas/prueba_paneles.gd
godot --fixed-fps 60 --path . --script res://pruebas/prueba_marcha.gd -- carpeta
godot --path . --script res://pruebas/prueba_historia.gd -- carpeta
godot --headless --path . --script res://pruebas/prueba_capitulos.gd
godot --path . --script res://pruebas/prueba_capitulos.gd -- carpeta
godot --headless --path . --script res://pruebas/prueba_cinematicas.gd
godot --path . --fixed-fps 24 --script res://pruebas/filmar_escena.gd -- ascenso
godot --path . --script res://pruebas/prueba_expedicion.gd -- carpeta
godot --path . --script res://pruebas/prueba_contratos.gd -- carpeta
godot --path . --script res://pruebas/prueba_sitios.gd -- carpeta asalto
godot --path . --script res://pruebas/prueba_ciudades.gd -- carpeta
godot --path . --script res://pruebas/prueba_campos.gd -- carpeta
godot --headless --path . --script res://pruebas/prueba_escenarios.gd -- 10 mediano
godot --path . --script res://pruebas/prueba_escenarios.gd -- jugar carpeta puente
godot --path . --script res://pruebas/prueba_pantalla.gd -- carpeta 4 rapida
godot --path . --script res://pruebas/prueba_tropa.gd -- carpeta
godot --path . --fixed-fps 24 --script res://pruebas/filmar_cerca.gd -- carpeta marcha
godot --path . --script res://pruebas/prueba_cierre.gd -- carpeta gana
godot --path . --windowed --resolution 480x270 --script res://pruebas/prueba_tirones.gd
godot --path . --script res://pruebas/prueba_menu.gd -- carpeta
godot --path . --script res://pruebas/prueba_guia.gd -- carpeta
godot --headless --path . --script res://pruebas/prueba_personalizada.gd
godot --path . --script res://pruebas/prueba_personalizada.gd -- carpeta
godot --path . --resolution 1280x720 --script res://herramientas/sacar_campos.gd
godot --path . --resolution 1600x900 --script res://herramientas/sacar_paginas.gd
godot --path . --resolution 1600x900 --script res://herramientas/sacar_carteles.gd
godot --path . --resolution 1600x900 --script res://herramientas/sacar_historia.gd
godot --path . --script res://pruebas/filmar.gd -- carpeta choque
godot --path . --fixed-fps 30 --write-movie cuadro.avi --script res://pruebas/filmar_formaciones.gd -- cuadro
godot --path . --script res://pruebas/muestrario.gd -- foto.png muertes
godot --path . --script res://pruebas/prueba_muertes.gd -- foto.png lomas lomadas
godot --path . --script res://pruebas/prueba_vistas.gd -- carpeta monte vado tarde lluvia
godot --headless --path . --export-release Windows exportado/Independencia.exe
```

La primera prueba compara con la tabla de ejemplos de las reglas; el número son las batallas simuladas por nivel (opcional). `prueba_campania` revisa las cuentas de la campaña y simula partidas (con dos números, de qué semilla a cuál, simula los contratos hasta coronel); `prueba_asalto` revisa las reglas de las ciudades y `prueba_guerra`, los sitios y conquistas en el mapa; `prueba_habilidades` revisa el árbol y cada habilidad (con un número y una lista, mide cuánto se gana con ellas); `prueba_general` las recorre con clics; `prueba_categorias` revisa las categorías, los rivales y unir unidades (con un número, mide cuánto pesa cada categoría), y `prueba_unir` recluta, asciende y une con clics; `prueba_formaciones` revisa las formaciones y mide cuánto pesan (con `pantalla`, las prueba con clics); `prueba_mapa` recorre la campaña con clics, `prueba_paneles` mide que el panel de cada lugar entre en la pantalla, `prueba_historia`, el comienzo con cada final de la batalla del valle, `prueba_capitulos`, los capítulos, el cierre y el guardado, `prueba_cinematicas`, todas las cinemáticas y cuándo aparecen, `prueba_expedicion`, las expediciones, y `prueba_contratos`, los contratos y ascensos; `prueba_sitios` recorre los sitios con clics (`mapa`, `asalto` o `defensa`); `prueba_ciudades` saca una foto de cada ciudad; `prueba_campos` saca una foto de cada campo; `prueba_escenarios` mide si cada campo es parejo y juega uno en pantalla; `prueba_pantalla` juega la batalla del valle entera, `prueba_menu` recorre el menú, `prueba_guia` hace la batalla guiada con clics y pasa las páginas, y `prueba_personalizada` llena todos los campos y, con carpeta, arma y pelea una batalla con clics. `filmar_escena` muestra una cinemática suelta (con `--write-movie`, la graba). `muestrario` muestra las figuras (con `muertes`, las caídas; con `categorias`, los uniformes), `prueba_muertes`, una fila de caídos sobre el terreno, y `prueba_vistas`, un campo desde varios ángulos.

El fondo del menú y las muestras de calidad de las opciones se rehacen con `herramientas/sacar_menu.gd`; cómo, está al comienzo del archivo.

El mapa de la campaña (el dibujo, las alturas y los ríos) se rehace con `python herramientas/dibujar_mapa.py datos imagenes`; qué datos bajar está al comienzo del archivo.

## Créditos

Música de combate propia (`herramientas/armar_musica.py`, banco FluidR3, MIT). Música del menú de Alexander Zhelanov y Stian Grenborgen (FreeCol, CC BY 4.0) y efectos armados con muestras de Freedoom (BSD de 3 cláusulas) y MegaGlest (CC BY-SA 3.0), con `herramientas/armar_sonidos.py`. El detalle está en `sonidos/CREDITOS.txt`; la atribución de la música tiene que seguir en el juego.

El mapa usa Natural Earth (dominio público) y Terrain Tiles de Mapzen (SRTM, GMTED2010 y ETOPO1). Las imágenes del menú son propias y las texturas del campo de batalla salen de Poly Haven (CC0) (`imagenes/CREDITOS.txt`).

Tipografías IM Fell English SC y Alegreya, con licencia SIL OFL (en `fuentes/`).
