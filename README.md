# INDEPENDENCIA

Juegazo: batallas por turnos en 3D en las guerras de independencia sudamericanas. Hecho con Godot 4.8.

Por ahora tiene la batalla de prueba 7 contra 7, con figuras simples, para ver si pelear es divertido.

## Jugar

- **Con el .exe:** abrir `Independencia.exe`. No se instala nada.
- **Con Godot 4.8:** importar esta carpeta (`project.godot`) y apretar F5.

## Ajustar

- `scripts/reglas.gd`: hombres, tiro, choque, defensa, alcance, terreno, moral y mapa. Los valores están arriba de todo.
- `scripts/rival.gd`: planes, niveles, estilos y formaciones del rival.
- `scripts/interfaz.gd`: paneles, botones, menús y colores. Los íconos están en `iconos/`.
- `scripts/figuras.gd`: modelos y animaciones provisorios, cuadro por cuadro, a reemplazar por los realistas.

## Probar y exportar

```
godot --headless --import --path .
godot --headless --path . --script res://pruebas/prueba_reglas.gd -- 40
godot --path . --script res://pruebas/prueba_pantalla.gd -- carpeta 4 rapida
godot --path . --script res://pruebas/filmar.gd -- carpeta choque
godot --headless --path . --export-release Windows exportado/Independencia.exe
```

La primera prueba compara con la tabla de ejemplos de las reglas; el número son las batallas simuladas por nivel (opcional). La segunda juega una batalla entera con clics.

## Créditos

Música de Alexander Zhelanov y Stian Grenborgen (FreeCol, CC BY 4.0) y efectos armados con muestras de Freedoom (BSD de 3 cláusulas) y MegaGlest (CC BY-SA 3.0), con `herramientas/armar_sonidos.py`. El detalle está en `sonidos/CREDITOS.txt`; la atribución de la música tiene que seguir en el juego.

Tipografías IM Fell English SC y Alegreya, con licencia SIL OFL (en `fuentes/`).
