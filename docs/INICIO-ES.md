# OpenTrialDesign 0.5.2 en español

## Ejecución local

En la carpeta del proyecto, con Docker y Compose v2 instalados, ejecute
`docker compose up --build -d`. Espere a que `docker compose ps` indique
que el servicio está listo y abra [localhost:3838](http://localhost:3838).
Seleccione **ES** en la barra superior. Para cerrar el servicio, ejecute
`docker compose down`.

## Reproducir el primer estudio

1. Abra **Análisis avanzados** y seleccione **Comparaciones de Dunnett**.
2. Mantenga tres tratamientos y un control, diferencia de 0,5, desviación
   estándar conocida de 1, alfa unilateral de 0,025 y potencia por comparación de 0,8.
3. Revise los supuestos y ejecute el análisis. Se esperan 82 participantes por
   brazo, 328 en total y una potencia del 80,31% por comparación.
4. Cambie el número de brazos. El aviso de desactualización indica que los
   archivos aún reflejan el cálculo anterior. Vuelva a calcular para aplicar
   el cambio.
5. En **Proyectos y exportaciones**, guarde el JSON y el script de R. En
   **Informes científicos**, elija el cálculo guardado y Word, HTML o PDF.

## Elegir el método

- El planificador permite incluir centros, costes y tiempo de reclutamiento.
  El diseño por conglomerados supone tamaños iguales y grupos independientes.
- La bioequivalencia usa dos secuencias AB/BA. Justifique los límites y el
  intervalo entre períodos. Introduzca el coeficiente de variación como fracción.
- La comparación bayesiana usa recuentos agregados de respuestas favorables.
  La probabilidad posterior no determina por sí sola el error de tipo I.
- La simulación de reclutamiento incluye preparación y seguimiento en el plazo.
  Los percentiles de duración reflejan variación entre estudios. El intervalo
  de Monte Carlo mide la precisión de la probabilidad estimada.

La biblioteca acepta títulos traducidos, títulos en inglés y códigos como
`TD-023`. La salida técnica de los motores conserva el idioma original.
Use datos sintéticos y solicite revisión estadística independiente antes
de aplicar los resultados a un protocolo. Consulte la [guía completa](../vignettes/user-guide.Rmd).
