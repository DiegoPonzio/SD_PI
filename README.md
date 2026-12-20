# Control de Tráfico con Sistemas Digitales

Proyecto integrador de la asignatura **Sistemas Digitales**, orientado al control semafórico de cuatro intersecciones viales en cuadrícula $2 \times 2$, el conteo direccional de vehículos (Norte, Sur, Este y Oeste) y el registro histórico diario durante 365 días.

## Estructura del repositorio

* `semaforo_fsm.v`: máquina de estados finitos (FSM) estructural para el control de fases semafóricas.
* `control_trafico_top.v`: integración de las cuatro intersecciones, divisor de frecuencia (1 Hz), contadores direccionales y memoria de registro anual.
* `tb_control_trafico.v`: banco de pruebas (*testbench*) para simulación.


## Arquitectura y lógica

El sistema se divide en tres bloques síncronos bajo un reloj maestro (`CLK`) y reinicio global (`RST`):

* **Coordinador de red**: sincroniza las intersecciones (Noroeste, Noreste, Suroeste y Sureste) para favorecer el flujo continuo.
* **Controladores locales (`I1`–`I4`)**: FSM de 4 fases con biestables tipo D y decodificador combinacional (`AND`, `OR`, `NOT`) para evitar luces verdes o amarillas simultáneas en ejes perpendiculares.
* **Detección, conteo y registro**: valida el paso vehicular con sensores consecutivos (`A` y `B`) y una FSM de 3 Flip-Flops D (`Q2, Q1, Q0`) que genera pulsos `INC`/`DEC` hacia contadores bidireccionales o acumuladores por dirección, volcando el acumulado diario a memoria al cierre de cada jornada.

## Simulación y verificación

1. Abre los módulos en tu entorno HDL (por ejemplo, ModelSim o Icarus Verilog) o en Logisim para la lógica de conteo.
2. Compila `control_trafico_top.v` junto con `tb_control_trafico.v` para validar transiciones de fase, pulsos de conteo y reinicio diario.
3. Ajusta el parámetro `CLK_FREQ` según la frecuencia de reloj de tu FPGA o simulación.

## Alcances y limitaciones

* **Alcances**: control escalable de 4 intersecciones, conteo separado por sentido cardinal y retención estadística anual.
* **Limitaciones**: temporización de ciclo fijo (sin control adaptativo), ausencia de fases peatonales dedicadas y almacenamiento local sin enlace telemetría/UART/Ethernet.