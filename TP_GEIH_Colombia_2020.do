*==============================================================================
* TP Desarrollo Económico Aplicado - Maestría en Economía Aplicada (UBA)
* Encuestas de hogares 2020 - Colombia (GEIH, DANE)
* Alumnos: César Leonardo Ferrer y Santiago Martínez Soler
* Profesora: Vera Chiodi
*
* Arma la base de personas del primer (ene-mar) y segundo (abr-jun) trimestre
* de 2020 y construye las variables pedidas por la cátedra.
*
* Insumos: los zips mensuales de la GEIH 2020 del DANE (1.Enero.zip a
* 6.Junio.zip), en la carpeta $root/zips.
*
* Descarga de las bases (DANE, catálogo DANE-DIMPE-GEIH-2020):
*   https://microdatos.dane.gov.co/index.php/catalog/780/get-microdata
*   Bajar los archivos Enero, Febrero, Marzo, Abril, Mayo y Junio.
* Resultado: geih_colombia_2020_q1q2.dta (variable trimestre: 1 = Q1, 2 = Q2;
* variable mes_n: 1 = enero ... 6 = junio).
*
* Disponibilidad:
* - De marzo a junio, en las cabeceras (CLASE==1) se usó un formulario
* telefónico reducido. Solo pregunta ingreso del empleo principal, horas,
* posición ocupacional y, desde mayo, salud, pensión, tamaño y lugar de
* trabajo. El resto (rural) siguió con el formulario completo.
* - La tabla "Otros ingresos" solo está en enero y febrero. Por eso el ingreso
* total individual y del hogar (y sus deciles) solo existen en ene-feb.
* - "Sick leave days", "Formal receipt for payment" y "No receipt for payment"
* no tienen pregunta equivalente en la GEIH 2020: no se construyen.
*==============================================================================

clear all
set more off
version 16

* --- Carpeta con la subcarpeta zips -------------------------------------------
global root "C:/Users/FARAH MOHALEM/Documents/MAESTRIA/geih_colombia_2020_q1q2"
*------------------------------------------------------------------------------

global zips "$root/zips"
global raw "$root/raw"
cap mkdir "$raw"

*==============================================================================
* 1. Descomprimir los zips de enero a junio (con tar, incluido en Windows 10/11)
*==============================================================================
local zip01 "1.Enero.zip"
local zip02 "2.Febrero.zip"
local zip03 "3.Marzo.zip"
local zip04 "4.Abril.zip"
local zip05 "5.Mayo.zip"
local zip06 "6.Junio.zip"

foreach m in 01 02 03 04 05 06 {
    cap mkdir "$raw/m`m'"
    shell tar -xf "$zips/`zip`m''" -C "$raw/m`m'"
    local sub : dir "$raw/m`m'" dirs "*"
    if `"`sub'"' == "" {
        di as error "No se pudo descomprimir `zip`m''"
        exit 601
    }
    di as result "Mes `m' descomprimido"
}

*==============================================================================
* 2. Bases de Q1 y Q2 y variables
*==============================================================================
local usar DIRECTORIO SECUENCIA_P ORDEN HOGAR CLASE AREA DPTO MES FEX_C ///
    P6040 P6020 P6050 P6090 P6100 P6110 OCI DSI INI PETI ///
    P6430 P6500 P6750 P6760 P550 P6510S1 P6510S2 P6545S1 P6545S2 ///
    P6580S1 P6580S2 P6585S1A1 P6585S1A2 P6585S2A1 P6585S2A2 ///
    P6585S3A1 P6585S3A2 P6585S4A1 P6585S4A2 ///
    P6630S1A1 P6630S2A1 P6630S3A1 P6630S4A1 P6630S6A1 ///
    P7040 P7045 P7070 P6800 P7090 P7110 P7120 P7130 P7150 ///
    P6880 P6426 P6440 P6460 P6590 P6424S1 P6424S2 P6920 ///
    RAMA2D_R4 RAMA4D_R4 OFICIO P6240 P6250 ///
    P7500S1A1 P7500S2A1 P7500S3A1 ///
    P7510S1A1 P7510S2A1 P7510S3A1 P7510S5A1 P7510S6A1 P7510S7A1

tempfile acum ocu oi ft

foreach m in 01 02 03 04 05 06 {

    local sub : dir "$raw/m`m'" dirs "*"
    local sub : word 1 of `sub'
    local dtadir "$raw/m`m'/`sub'/DTA"

    * --- ocupados
    local f : dir "`dtadir'" files "Ocupados*", respectcase
    local f : word 1 of `f'
    use "`dtadir'/`f'", clear
    rename *, upper
    keep DIRECTORIO SECUENCIA_P ORDEN P* RAMA2D_R4 RAMA4D_R4 OFICIO
    save `ocu', replace

    * --- fuerza de trabajo (¿trabajó la semana pasada?)
    local f : dir "`dtadir'" files "Fuerza*", respectcase
    local f : word 1 of `f'
    use "`dtadir'/`f'", clear
    rename *, upper
    keep DIRECTORIO SECUENCIA_P ORDEN P6240 P6250
    save `ft', replace

    * --- otros ingresos (solo existe en enero y febrero)
    local f : dir "`dtadir'" files "Otros ingresos*", respectcase
    local hay_oi = (`"`f'"' != "")
    if `hay_oi' {
        local f : word 1 of `f'
        use "`dtadir'/`f'", clear
        rename *, upper
        keep DIRECTORIO SECUENCIA_P ORDEN P7500* P7510*
        save `oi', replace
    }

    * --- personas
    local f : dir "`dtadir'" files "*ersonas*", respectcase
    local f : word 1 of `f'
    use "`dtadir'/`f'", clear
    rename *, upper
    cap rename FEX_C_2011 FEX_C

    merge 1:1 DIRECTORIO SECUENCIA_P ORDEN using `ocu', nogen keep(master match)
    merge 1:1 DIRECTORIO SECUENCIA_P ORDEN using `ft', nogen keep(master match)
    if `hay_oi' merge 1:1 DIRECTORIO SECUENCIA_P ORDEN using `oi', nogen keep(master match)

    local keep ""
    foreach v of local usar {
        cap confirm variable `v'
        if !_rc local keep `keep' `v'
    }
    keep `keep'
    destring _all, replace
    gen mes_n = real("`m'")

    if "`m'" != "01" append using `acum', force
    save `acum', replace
    di as result "Mes `m' listo (otros ingresos: `hay_oi')"
}

use `acum', clear

* variables que no existen en ningún mes quedan creadas como missing
foreach v of local usar {
    cap confirm variable `v'
    if _rc gen `v' = .
}

*------------------------------------------------------------------------------
* Auxiliares
*------------------------------------------------------------------------------
gen trimestre = cond(mes_n <= 3, 1, 2)
gen form_reducido = (CLASE == 1 & mes_n >= 3)
gen ocu = (OCI == 1)
gen asal = ocu & inlist(P6430, 1, 2, 3, 8)
gen indep = ocu & inlist(P6430, 4, 5, 9)
gen miembro = !inlist(P6050, 6, 7, 8) // excluye servicio doméstico, pensionistas y trabajadores

label var trimestre "Trimestre (1=ene-mar, 2=abr-jun)"
label define trimestre 1 "Q1 (ene-mar 2020)" 2 "Q2 (abr-jun 2020)"
label values trimestre trimestre
label var form_reducido "Formulario telefónico reducido (cabecera, mar-jun)"

label var mes_n "Mes de 2020"
label define mes_n 1 "Ene" 2 "Feb" 3 "Mar" 4 "Abr" 5 "May" 6 "Jun"
label values mes_n mes_n

* Régimen normativo vigente durante la mayor parte de cada mes
gen regimen = mes_n
replace regimen = 1 if mes_n <= 2
replace regimen = mes_n - 1 if mes_n >= 3
label var regimen "Régimen de aislamiento vigente en el mes"
label define regimen ///
    1 "Ene-feb: sin restricciones" ///
    2 "Mar: aislamiento desde el 25/3 (D457)" ///
    3 "Abr: aislamiento estricto (D457 y D531)" ///
    4 "May: reapertura de construcción, industria y parte del comercio (D593, D636)" ///
    5 "Jun: reapertura amplia, incluido el servicio doméstico (D749)"
label values regimen regimen

* montos: 98 = no sabe, 99 = no informa
foreach v in P6500 P6750 P550 P7070 P6510S1 P6545S1 P6580S1 ///
             P6585S1A1 P6585S2A1 P6585S3A1 P6585S4A1 ///
             P6630S1A1 P6630S2A1 P6630S3A1 P6630S4A1 P6630S6A1 ///
             P7500S1A1 P7500S2A1 P7500S3A1 ///
             P7510S1A1 P7510S2A1 P7510S3A1 P7510S5A1 P7510S6A1 P7510S7A1 {
    replace `v' = . if inlist(`v', 98, 99)
}

*------------------------------------------------------------------------------
* Ingresos (mensuales, pesos corrientes)
*------------------------------------------------------------------------------
* Main job income
gen ing_ppal = .
replace ing_ppal = P6500 if asal
replace ing_ppal = P6750 / P6760 if indep & P6760 > 0 & !missing(P6760)
replace ing_ppal = P550 / 12 if indep & missing(ing_ppal) & !missing(P550)
replace ing_ppal = 0 if ocu & inlist(P6430, 6, 7)

* Monthly wage extras: horas extras, primas, bonificaciones y subsidios no
* incluidos en el salario declarado + primas anuales / 12
gen extras_sal = 0 if asal & !form_reducido
foreach par in "P6510S1 P6510S2" "P6545S1 P6545S2" "P6580S1 P6580S2" ///
               "P6585S1A1 P6585S1A2" "P6585S2A1 P6585S2A2" ///
               "P6585S3A1 P6585S3A2" "P6585S4A1 P6585S4A2" {
    local a : word 1 of `par'
    local b : word 2 of `par'
    replace extras_sal = extras_sal + `a' if !missing(extras_sal, `a') & `b' == 2
}
foreach s in 1 2 3 4 6 {
    replace extras_sal = extras_sal + P6630S`s'A1 / 12 if !missing(extras_sal, P6630S`s'A1)
}

* Other job income
gen ing_sec = P7070 if ocu & !form_reducido & P7040 == 1
replace ing_sec = 0 if ocu & !form_reducido & P7040 == 2

* Total non work income (solo ene-feb): mensuales + últimos 12 meses / 12
gen ing_nolab = 0 if mes_n <= 2 & PETI == 1
foreach v in P7500S1A1 P7500S2A1 P7500S3A1 {
    replace ing_nolab = ing_nolab + `v' if !missing(ing_nolab, `v')
}
foreach v in P7510S1A1 P7510S2A1 P7510S3A1 P7510S5A1 P7510S6A1 P7510S7A1 {
    replace ing_nolab = ing_nolab + `v' / 12 if !missing(ing_nolab, `v')
}

* Total individual income (solo ene-feb)
egen ing_lab = rowtotal(ing_ppal extras_sal ing_sec)
gen ing_ind = ing_lab + ing_nolab if mes_n <= 2
drop ing_lab

* Household income y per capita
gen ing_ind_m = ing_ind if miembro
bysort mes_n DIRECTORIO SECUENCIA_P: egen ing_hogar = total(ing_ind_m), missing
bysort mes_n DIRECTORIO SECUENCIA_P: egen n_miembros = total(miembro)
gen ing_pc = ing_hogar / n_miembros
drop ing_ind_m

* Deciles (ponderados, dentro de cada trimestre)
gen dec_ing = .
gen dec_ingpc = .
forvalues t = 1/2 {
    qui count if trimestre == `t' & P6050 == 1 & !missing(ing_hogar)
    if r(N) > 0 {
        xtile tmp = ing_hogar [pw = FEX_C] if trimestre == `t' & P6050 == 1, nq(10)
        replace dec_ing = tmp if trimestre == `t' & P6050 == 1
        drop tmp
        xtile tmp = ing_pc [pw = FEX_C] if trimestre == `t' & miembro, nq(10)
        replace dec_ingpc = tmp if trimestre == `t' & miembro
        drop tmp
    }
}
bysort mes_n DIRECTORIO SECUENCIA_P: egen tmp = max(dec_ing)
replace dec_ing = tmp
drop tmp

*------------------------------------------------------------------------------
* Horas
*------------------------------------------------------------------------------
gen hrs_ppal = P6800 if ocu
gen hrs_sec = P7045 if ocu & P7040 == 1
replace hrs_sec = 0 if ocu & P7040 == 2

*------------------------------------------------------------------------------
* Salud
*------------------------------------------------------------------------------
gen salud_publica = (P6100 == 3) if inlist(P6090, 1, 2) // régimen subsidiado
gen sin_salud = (P6090 == 2) if inlist(P6090, 1, 2)

*------------------------------------------------------------------------------
* Empleo, horas deseadas y búsqueda (universo: ocupados)
*------------------------------------------------------------------------------
gen un_empleo = (P7040 == 2) if ocu & inlist(P7040, 1, 2)
gen multi_empleo = (P7040 == 1) if ocu & inlist(P7040, 1, 2)
gen quiere_mas_hrs = (P7090 == 1) if ocu & inlist(P7090, 1, 2)
gen quiere_disp_mas_hrs = (P7090 == 1 & P7120 == 1) if ocu & inlist(P7090, 1, 2)
gen busca_mas_hrs = (P7090 == 1 & P7110 == 1) if ocu & inlist(P7090, 1, 2)
gen busca_otro_empleo = (P7150 == 1) if ocu & inlist(P7130, 1, 2)

* Subempleo por insuficiencia de horas: quiere y puede trabajar más, y
* trabaja normalmente menos de 48 horas en total (umbral del DANE)
gen hrs_tot = hrs_ppal + hrs_sec
gen subempleado = (P7090 == 1 & P7120 == 1 & hrs_tot < 48) ///
                   if ocu & inlist(P7090, 1, 2) & !missing(hrs_tot)
gen pleno_empleo = 1 - subempleado
drop hrs_tot

*------------------------------------------------------------------------------
* Sector y lugar de trabajo (universo: ocupados)
*------------------------------------------------------------------------------
gen sector_publico = (P6430 == 2) if ocu & !missing(P6430)
gen sector_privado = (P6430 == 1) if ocu & !missing(P6430)
gen servicio_domestico = (P6430 == 3) if ocu & !missing(P6430)

gen lugar_oficina_negocio_finca = inlist(P6880, 7, 8) if ocu & inrange(P6880, 1, 11)
gen lugar_casa_cliente = (P6880 == 2) if ocu & inrange(P6880, 1, 11)
gen lugar_calle_movil = inlist(P6880, 4, 5, 6) if ocu & inrange(P6880, 1, 11)

*------------------------------------------------------------------------------
* Antigüedad (meses continuos en la empresa, universo: ocupados)
*------------------------------------------------------------------------------
gen antig_1a5 = inrange(P6426, 12, 60) if ocu & !missing(P6426)
gen antig_mas5 = (P6426 > 60) if ocu & !missing(P6426)

*------------------------------------------------------------------------------
* Beneficios (universo: asalariados, salvo salud y pensión: ocupados)
*------------------------------------------------------------------------------
gen contrato_indef = (P6440 == 1 & P6460 == 1) if asal & inlist(P6440, 1, 2)
gen comida = (P6590 == 1) if asal & inlist(P6590, 1, 2, 9)
gen vacaciones = (P6440 == 1 & P6424S1 == 1) if asal & inlist(P6440, 1, 2)
gen prima_navidad = (P6440 == 1 & P6424S2 == 1) if asal & inlist(P6440, 1, 2)
gen salud_por_trabajo = (P6100 == 1 & inlist(P6110, 1, 4)) if ocu & inlist(P6090, 1, 2)
gen aporte_pension = (P6920 == 1) if ocu & inlist(P6920, 1, 2, 3)

*------------------------------------------------------------------------------
* Conversor OFICIO (CNO-70 / CIUO-68, 2 dígitos) a ISCO-08 (2 dígitos)
* Equivalente al conversor CNO (Argentina) -> ISCO-08 de la cátedra. En
* Colombia OFICIO tiene solo 2 dígitos (sin dígito de calificación), por lo
* que la correspondencia es aproximada: se asigna el grupo ISCO-08 principal
* de cada grupo CIUO-68. Casos ambiguos: 07 enfermería (32/22), 49
* vendedores n.c.p. (95/52), 55 conserjes (91/515), 62 trabajadores
* agropecuarios (92/61), 60 administradores agropecuarios (13/61), 56
* lavanderos y tintoreros (8157/9121: se asignan a 81, operadores de
* máquinas de lavandería, para no incluirlos entre los limpiadores).
*------------------------------------------------------------------------------
recode OFICIO ///
    (1 2 5 8             = 21) /// científicos, ingenieros, matemáticos
    (6                   = 22) /// médicos, odontólogos, veterinarios
    (7                   = 32) /// enfermería y otros técnicos de salud
    (3 4 70              = 31) /// técnicos, oficiales de navegación, capataces
    (9 12 14 15 16 17 19 = 26) /// economistas, juristas, artistas, etc.
    (11                  = 24) /// contadores
    (13                  = 23) /// docentes
    (18                  = 34) /// deportistas
    (20                  = 11) /// legisladores y altos funcionarios
    (21                  = 12) /// gerentes
    (40 50 51            = 14) /// gerentes de comercio, hotelería y restaurantes
    (60                  = 13) /// administradores agropecuarios
    (30 31 43 44         = 33) /// supervisores administrativos, agentes comerciales
    (32 34 39            = 41) /// oficinistas, mecanógrafos
    (33 35               = 43) /// contables, supervisores de transporte
    (38                  = 42) /// telefonistas
    (37                  = 44) /// carteros
    (36 52 53 57 59      = 51) /// cocineros, meseros, peluqueros, otros servicios
    (41 42 45            = 52) /// comerciantes y vendedores
    (49                  = 95) /// vendedores ambulantes y n.c.p.
    (58                  = 54) /// protección y vigilancia
    (54 55               = 91) /// limpiadores y asistentes
    (61                  = 61) /// agricultores
    (63 64               = 62) /// forestales y pescadores
    (62                  = 92) /// trabajadores agropecuarios
    (82 93 95            = 71) /// construcción, pintores, canteros
    (83 84 87            = 72) /// metalurgia, mecánicos, soldadores
    (88 89 92 94         = 73) /// joyeros, alfareros, gráficos, artesanos
    (85                  = 74) /// electricistas
    (76 77 78 79 80 81   = 75) /// alimentos, textiles, calzado, madera
    (86                  = 35) /// operadores de equipos de sonido y emisión
    (56 71 72 73 74 75 90 91 96 = 81) /// operadores de planta y máquinas (incl. lavandería)
    (97 98               = 83) /// conductores y operadores de equipos
    (99                  = 93) /// peones
    (0                   = .)  /// sin clasificar
    if ocu, gen(isco08_2d)

gen isco08_1d = floor(isco08_2d / 10)
label define isco08_1d 1 "Directores y gerentes" 2 "Profesionales" ///
    3 "Técnicos" 4 "Apoyo administrativo" 5 "Servicios y vendedores" ///
    6 "Agropecuarios calificados" 7 "Oficiales y artesanos" ///
    8 "Operadores de máquinas" 9 "Ocupaciones elementales"
label values isco08_1d isco08_1d

*------------------------------------------------------------------------------
* Trabajadores de limpieza (ocupación, no sector)
* Como en Argentina, son el grupo 91 de la ISCO-08 ("Limpiadores y
* asistentes"), en todos los sectores en que trabajan. En OFICIO (CNO-70):
*   54: servicio doméstico (empleadas domésticas, camareras de piso)
*   55: conserjes, limpiadores y afines
* No se incluyen los lavanderos y tintoreros (56).
*------------------------------------------------------------------------------
gen trab_limpieza           = (isco08_2d == 91)      if ocu & inrange(OFICIO, 1, 99)
gen trab_limpieza_estricta  = (OFICIO == 55)         if ocu & inrange(OFICIO, 1, 99)

*------------------------------------------------------------------------------
* Trabajo efectivo: la GEIH cuenta como ocupado a quien trabajó al menos una
* hora en la semana de referencia o tenía empleo y no trabajó (ausencia
* temporal: vacaciones, licencia o, en 2020, la cuarentena).
* trabajo_efectivo = 1 si trabajó (P6240 == 1: la actividad principal fue
* trabajar, o P6250 == 1: hizo alguna actividad paga de una hora o más).
*------------------------------------------------------------------------------
gen trabajo_efectivo = (P6240 == 1 | P6250 == 1) if ocu
label define trabajo_efectivo 0 "Con empleo, no trabajó" 1 "Trabajó"
label values trabajo_efectivo trabajo_efectivo

* grupo CIIU a 3 dígitos (para armar los sectores)
gen ciiu3 = floor(RAMA4D_R4 / 10) if ocu & RAMA4D_R4 > 0

*------------------------------------------------------------------------------
* Sector de actividad: los 10 sectores con más trabajadores de limpieza en Q1
* 2020, siguiendo la lista de Argentina. Juntos cubren el 89% de los
* trabajadores de limpieza; el resto va a "Otros". La distribución completa
* por división CIIU está en la sección 4.
*------------------------------------------------------------------------------
gen sector = 11 if ocu & !missing(ciiu3)
replace sector = 1  if ocu & ciiu3 == 970                   // hogares empleadores
replace sector = 2  if ocu & inrange(ciiu3, 851, 856)       // educación
replace sector = 3  if ocu & inrange(ciiu3, 841, 843)       // administración pública
replace sector = 4  if ocu & inlist(ciiu3, 811, 812)        // servicios a edificios y limpieza
replace sector = 5  if ocu & inrange(ciiu3, 861, 869)       // salud humana
replace sector = 6  if ocu & ciiu3 == 949                   // otras asociaciones
replace sector = 7  if ocu & ciiu3 == 889                   // asistencia social sin alojamiento
replace sector = 8  if ocu & ciiu3 == 682                   // inmobiliarias (propiedad horizontal)
replace sector = 9  if ocu & inrange(ciiu3, 551, 559)       // alojamiento
replace sector = 10 if ocu & inrange(ciiu3, 931, 932)       // deportes y recreación

label define sector ///
    1  "Hogares empleadores de personal doméstico" ///
    2  "Educación" ///
    3  "Administración pública" ///
    4  "Servicios a edificios y limpieza general" ///
    5  "Salud humana" ///
    6  "Otras asociaciones n.c.p." ///
    7  "Asistencia social sin alojamiento" ///
    8  "Actividades inmobiliarias (incl. propiedad horizontal)" ///
    9  "Alojamiento (hoteles y similares)" ///
    10 "Actividades deportivas y recreativas" ///
    11 "Otros"
label values sector sector

*------------------------------------------------------------------------------
* Sección CIIU Rev. 4 A.C. (21 grandes sectores, A a U): cubre todos los
* sectores de la economía, para ver a todos los ocupados y a todos los
* trabajadores de limpieza sin agrupar en "Otros".
*------------------------------------------------------------------------------
gen seccion = .
replace seccion = 1  if ocu & inrange(RAMA2D_R4, 1, 3)
replace seccion = 2  if ocu & inrange(RAMA2D_R4, 5, 9)
replace seccion = 3  if ocu & inrange(RAMA2D_R4, 10, 33)
replace seccion = 4  if ocu & RAMA2D_R4 == 35
replace seccion = 5  if ocu & inrange(RAMA2D_R4, 36, 39)
replace seccion = 6  if ocu & inrange(RAMA2D_R4, 41, 43)
replace seccion = 7  if ocu & inrange(RAMA2D_R4, 45, 47)
replace seccion = 8  if ocu & inrange(RAMA2D_R4, 49, 53)
replace seccion = 9  if ocu & inrange(RAMA2D_R4, 55, 56)
replace seccion = 10 if ocu & inrange(RAMA2D_R4, 58, 63)
replace seccion = 11 if ocu & inrange(RAMA2D_R4, 64, 66)
replace seccion = 12 if ocu & RAMA2D_R4 == 68
replace seccion = 13 if ocu & inrange(RAMA2D_R4, 69, 75)
replace seccion = 14 if ocu & inrange(RAMA2D_R4, 77, 82)
replace seccion = 15 if ocu & RAMA2D_R4 == 84
replace seccion = 16 if ocu & RAMA2D_R4 == 85
replace seccion = 17 if ocu & inrange(RAMA2D_R4, 86, 88)
replace seccion = 18 if ocu & inrange(RAMA2D_R4, 90, 93)
replace seccion = 19 if ocu & inrange(RAMA2D_R4, 94, 96)
replace seccion = 20 if ocu & inrange(RAMA2D_R4, 97, 98)
replace seccion = 21 if ocu & RAMA2D_R4 == 99

label define seccion ///
    1  "A Agricultura, ganadería y pesca" ///
    2  "B Minas y canteras" ///
    3  "C Industria manufacturera" ///
    4  "D Electricidad y gas" ///
    5  "E Agua y residuos" ///
    6  "F Construcción" ///
    7  "G Comercio y reparación de vehículos" ///
    8  "H Transporte y almacenamiento" ///
    9  "I Alojamiento y comidas" ///
    10 "J Información y comunicaciones" ///
    11 "K Financieras y seguros" ///
    12 "L Inmobiliarias" ///
    13 "M Profesionales y técnicas" ///
    14 "N Servicios administrativos y de apoyo" ///
    15 "O Administración pública" ///
    16 "P Educación" ///
    17 "Q Salud y asistencia social" ///
    18 "R Arte y recreación" ///
    19 "S Otros servicios" ///
    20 "T Hogares empleadores" ///
    21 "U Organismos extraterritoriales"
label values seccion seccion

*------------------------------------------------------------------------------
* Dummy de cuarentena del sector en Q2 2020
* 1 = actividad no exceptuada del aislamiento preventivo obligatorio
*     (Decreto 457 de 2020, vigente desde el 25 de marzo y prorrogado en abril
*     por el Decreto 531); 0 = actividad exceptuada (esencial).
* Se clasifica por división CIIU (2 dígitos) y, en las divisiones mixtas
* (industria, comercio, servicios de apoyo), por clase CIIU (4 dígitos).
* Nota: construcción y parte de la industria reabrieron el 27 de abril
* (Decreto 593) y parte del comercio desde el 11 de mayo (Decreto 636).
* Diferencias con el ejemplo de Argentina: en Colombia quedaron exceptuados
* los servidores públicos necesarios para la emergencia (numeral 13) y las
* empresas de aseo de edificios públicos y comunes (numeral 24).
*------------------------------------------------------------------------------
gen cuarentena = 1 if ocu & inrange(RAMA2D_R4, 1, 99)

* divisiones exceptuadas: agro y minería; alimentos, bebidas, combustibles y
* farmacéuticos; servicios públicos; transporte, almacenamiento y correo;
* telecomunicaciones, medios y procesamiento de datos; finanzas; veterinarias;
* vigilancia; administración pública; salud y asistencia social; organismos
* extraterritoriales
replace cuarentena = 0 if ocu & (inrange(RAMA2D_R4, 1, 9) | inlist(RAMA2D_R4, 10, 11, 19, 21) ///
    | inrange(RAMA2D_R4, 35, 39) | inrange(RAMA2D_R4, 49, 53)                ///
    | inlist(RAMA2D_R4, 58, 60, 61, 62, 63) | inrange(RAMA2D_R4, 64, 66)    ///
    | inlist(RAMA2D_R4, 75, 80, 84, 99) | inrange(RAMA2D_R4, 86, 88))

* clases exceptuadas dentro de divisiones restringidas
* industria: abonos, agroquímicos, jabones y limpieza, papel higiénico,
* instrumentos médicos
replace cuarentena = 0 if ocu & inlist(RAMA4D_R4, 1709, 2012, 2021, 2023, 3250)
* comercio mayorista: materias primas agropecuarias, alimentos, bebidas,
* medicamentos, combustibles, agroquímicos
replace cuarentena = 0 if ocu & inlist(RAMA4D_R4, 4620, 4631, 4632, 4645, 4661, 4664)
* comercio minorista: supermercados, alimentos, bebidas, combustibles,
* droguerías, ventas móviles de alimentos, ventas por internet
replace cuarentena = 0 if ocu & inlist(RAMA4D_R4, 4711, 4721, 4722, 4723, 4724, 4729)
replace cuarentena = 0 if ocu & inlist(RAMA4D_R4, 4731, 4732, 4773, 4781, 4791)
* servicios: aseo de edificios, call centers, servicios funerarios
replace cuarentena = 0 if ocu & inlist(RAMA4D_R4, 8110, 8121, 8129, 8220, 9603)

label define cuarentena 0 "Sector exceptuado (esencial)" 1 "Sector en cuarentena"
label values cuarentena cuarentena

*------------------------------------------------------------------------------
* Dummy de cuarentena mes a mes (según el decreto vigente la mayor parte del
* mes). Sirve para comparar los meses según los cambios normativos.
*   Ene-mar: 0 en todos los sectores (el aislamiento rige desde el 25/3).
*   Abr: igual a cuarentena (Decretos 457 y 531).
*   May: reabren industria (CIIU 10-33) y construcción (41-43), Decreto
*        593 desde el 27/4; y venta de materiales de construcción y
*        ferretería (4752) y de libros y papelería (4761), Decreto 636
*        desde el 11/5.
*   Jun: Decreto 749 desde el 1/6: reabren el comercio mayorista y
*        minorista (45-47), el servicio doméstico (970), lavanderías y
*        peluquerías (9601, 9602), las actividades profesionales y técnicas
*        (69-74), y museos y bibliotecas (9101, 9102).
*------------------------------------------------------------------------------
gen cuarentena_mes = 0 if ocu & !missing(cuarentena) & mes_n <= 3
replace cuarentena_mes = cuarentena if ocu & mes_n >= 4
replace cuarentena_mes = 0 if ocu & mes_n >= 5 & !missing(cuarentena) ///
    & (inrange(RAMA2D_R4, 10, 33) | inrange(RAMA2D_R4, 41, 43) | inlist(RAMA4D_R4, 4752, 4761))
replace cuarentena_mes = 0 if ocu & mes_n == 6 & !missing(cuarentena) ///
    & (inrange(RAMA2D_R4, 45, 47) | ciiu3 == 970 | inrange(RAMA2D_R4, 69, 74) ///
       | inlist(RAMA4D_R4, 9601, 9602, 9101, 9102))
label values cuarentena_mes cuarentena

*------------------------------------------------------------------------------
* Sectores no-lockdown: los 10 sectores exceptuados de la cuarentena con más
* trabajadores de limpieza en Q1 2020, más "Otros no-lockdown".
* Solo se define para ocupados en sectores exceptuados (cuarentena == 0).
*------------------------------------------------------------------------------
gen sector_nolock = 11 if ocu & cuarentena == 0 & !missing(ciiu3)
replace sector_nolock = 1  if sector_nolock < . & inlist(ciiu3, 811, 812)     // servicios a edificios y limpieza
replace sector_nolock = 2  if sector_nolock < . & ciiu3 == 889                // asistencia social sin alojamiento
replace sector_nolock = 3  if sector_nolock < . & inrange(ciiu3, 841, 843)    // administración pública
replace sector_nolock = 4  if sector_nolock < . & inrange(ciiu3, 861, 869)    // salud humana
replace sector_nolock = 5  if sector_nolock < . & ciiu3 == 641                // intermediación monetaria (bancos)
replace sector_nolock = 6  if sector_nolock < . & ciiu3 == 522                // actividades auxiliares del transporte
replace sector_nolock = 7  if sector_nolock < . & ciiu3 == 471                // comercio no especializado, predominio alimentos
replace sector_nolock = 8  if sector_nolock < . & ciiu3 == 472                // comercio minorista de alimentos, bebidas y tabaco
replace sector_nolock = 9  if sector_nolock < . & inrange(ciiu3, 101, 110)    // elaboración de alimentos y bebidas
replace sector_nolock = 10 if sector_nolock < . & ciiu3 == 492                // transporte terrestre de pasajeros

label define sector_nolock ///
    1  "Servicios a edificios y limpieza general" ///
    2  "Asistencia social sin alojamiento" ///
    3  "Administración pública" ///
    4  "Salud humana" ///
    5  "Bancos (intermediación monetaria)" ///
    6  "Actividades auxiliares del transporte" ///
    7  "Supermercados (predominio de alimentos)" ///
    8  "Comercio minorista de alimentos y bebidas" ///
    9  "Elaboración de alimentos y bebidas" ///
    10 "Transporte terrestre de pasajeros" ///
    11 "Otros no-lockdown"
label values sector_nolock sector_nolock

*------------------------------------------------------------------------------
* Etiquetas (nombres de la lista de la cátedra)
*------------------------------------------------------------------------------
label var ing_hogar "Household income"
label var ing_pc "Per capita family income"
label var dec_ing "Decile income"
label var dec_ingpc "Decile pc income"
label var hrs_ppal "Week hours main job"
label var hrs_sec "Week hours other job"
label var ing_ind "Total individual income"
label var ing_sec "Other job income"
label var ing_ppal "Main job income"
label var extras_sal "Monthly wage extras"
label var ing_nolab "Total non work income"
label var salud_publica "Public health coverage"
label var sin_salud "No health coverage"
label var un_empleo "One job"
label var multi_empleo "More than one job"
label var quiere_mas_hrs "Want work more"
label var quiere_disp_mas_hrs "Want can work more"
label var busca_mas_hrs "Search + hrs to work last month"
label var busca_otro_empleo "Search another job"
label var subempleado "Under employed"
label var pleno_empleo "Full employed"
label var sector_publico "Public sector job"
label var sector_privado "Private sector job"
label var servicio_domestico "Domestic employee"
label var lugar_oficina_negocio_finca "Office business farm employee"
label var lugar_casa_cliente "At customers home"
label var lugar_calle_movil "Street mobile employee"
label var antig_1a5 "One to five years continous work"
label var antig_mas5 "More five years continuous work"
label var contrato_indef "Fixed employment"
label var comida "Free meal"
label var vacaciones "Paid holidays"
label var prima_navidad "Thirteenth month"
label var salud_por_trabajo "Medical insurance from work"
label var aporte_pension "Pension discount"
label var isco08_2d              "Ocupación ISCO-08, 2 dígitos (aprox. desde OFICIO CNO-70)"
label var isco08_1d              "Ocupación ISCO-08, gran grupo"
label var trab_limpieza          "Trabajador de limpieza, ISCO-08 91 (OFICIO 54 y 55)"
label var trab_limpieza_estricta "Trabajador de limpieza sin servicio doméstico (OFICIO 55)"
label var ciiu3                  "Grupo CIIU Rev. 4 A.C. (3 dígitos)"
label var sector                 "Sector (10 con más trabajadores de limpieza + Otros)"
label var seccion                "Sección CIIU Rev. 4 A.C. (A a U, todos los sectores)"
label var sector_nolock          "Sector no-lockdown (10 con más trabajadores de limpieza + Otros)"
label var cuarentena           "Sector en cuarentena en Q2 2020 (no exceptuado, Decreto 457/2020)"
label var cuarentena_mes       "Sector en cuarentena en el mes (decreto vigente)"
label var trabajo_efectivo     "Trabajó en la semana de referencia (ocupados)"

local vars ing_hogar ing_pc dec_ing dec_ingpc hrs_ppal hrs_sec ing_ind ing_sec ///
    ing_ppal extras_sal ing_nolab salud_publica sin_salud un_empleo multi_empleo ///
    quiere_mas_hrs quiere_disp_mas_hrs busca_mas_hrs busca_otro_empleo ///
    subempleado pleno_empleo sector_publico sector_privado servicio_domestico ///
    lugar_oficina_negocio_finca lugar_casa_cliente lugar_calle_movil ///
    antig_1a5 antig_mas5 contrato_indef comida vacaciones prima_navidad ///
    salud_por_trabajo aporte_pension

*------------------------------------------------------------------------------
* Control: medias ponderadas por trimestre
*------------------------------------------------------------------------------
tabstat `vars' [aw = FEX_C], by(trimestre) stat(mean n) columns(statistics) format(%12.3f)

keep DIRECTORIO SECUENCIA_P ORDEN HOGAR trimestre mes_n regimen form_reducido ///
     CLASE AREA DPTO FEX_C P6020 P6040 P6050 OCI DSI INI PETI ///
     RAMA2D_R4 RAMA4D_R4 ciiu3 OFICIO isco08_2d isco08_1d trab_limpieza trab_limpieza_estricta trabajo_efectivo sector seccion cuarentena cuarentena_mes sector_nolock `vars'
compress
order DIRECTORIO SECUENCIA_P ORDEN HOGAR trimestre mes_n regimen form_reducido ///
      CLASE AREA DPTO FEX_C P6020 P6040 P6050 OCI DSI INI PETI ///
     RAMA2D_R4 RAMA4D_R4 ciiu3 OFICIO isco08_2d isco08_1d trab_limpieza trab_limpieza_estricta trabajo_efectivo sector seccion cuarentena cuarentena_mes sector_nolock `vars'
save "$root/geih_colombia_2020_q1q2.dta", replace

*==============================================================================
* 3. Estructura de panel: ¿se pueden seguir hogares entre meses?
* Según la metodología del DANE, la GEIH rota segmentos y no es un panel.
* Resultado: 337 DIRECTORIO aparecen en dos meses (marzo-mayo y abril-mayo),
* pero no son las mismas personas: el sexo coincide ~50% de las veces, la
* edad (0 o 1 año de diferencia) ~3% y el área ~5%.
*==============================================================================
use "$root/geih_colombia_2020_q1q2.dta", clear

* 1) hogares (DIRECTORIO) en cuántos meses distintos aparecen
preserve
keep DIRECTORIO mes_n
duplicates drop
bysort DIRECTORIO: gen n_meses = _N
by DIRECTORIO: keep if _n == 1
tab n_meses
restore

* 2) ¿son las mismas personas? cruzar meses y comparar sexo, edad y área
foreach par in "3 5" "4 5" {
    local a : word 1 of `par'
    local b : word 2 of `par'

    preserve
    keep if mes_n == `b'
    keep DIRECTORIO SECUENCIA_P ORDEN P6020 P6040 AREA
    rename (P6020 P6040 AREA) (sexo_b edad_b area_b)
    tempfile mb
    save `mb'
    restore

    preserve
    keep if mes_n == `a'
    keep DIRECTORIO SECUENCIA_P ORDEN P6020 P6040 AREA
    merge 1:1 DIRECTORIO SECUENCIA_P ORDEN using `mb', keep(match) nogen
    di as result _n "Mes `a' vs mes `b': " _N " personas con el mismo identificador"
    gen mismo_sexo = P6020 == sexo_b
    gen edad_ok = inlist(edad_b - P6040, 0, 1)
    gen misma_area = AREA == area_b
    sum mismo_sexo edad_ok misma_area
    restore
}

*==============================================================================
* 4. Trabajadores de limpieza por sector y sectores en cuarentena
*==============================================================================
use "$root/geih_colombia_2020_q1q2.dta", clear

* tabla 1: distribución de los trabajadores de limpieza entre sectores y
* dummy de cuarentena de cada sector
tab sector trimestre if trab_limpieza == 1 [iw = FEX_C], col nofreq
tab sector cuarentena if trab_limpieza == 1, row nofreq

* todos los sectores (secciones CIIU A a U): ocupados y trabajadores de
* limpieza, y % de ocupados de cada sección en sectores en cuarentena
tab seccion trimestre if OCI == 1 [iw = FEX_C], col nofreq
tab seccion trimestre if trab_limpieza == 1 [iw = FEX_C], col nofreq
tab seccion cuarentena if OCI == 1 & trimestre == 1 [iw = FEX_C], row nofreq

* detalle por división CIIU (2 dígitos)
tab RAMA2D_R4 trimestre if trab_limpieza == 1 [iw = FEX_C], col nofreq

* tabla 2: trabajadores de limpieza en sectores no-lockdown
tab sector_nolock trimestre if trab_limpieza == 1 [iw = FEX_C], col nofreq

* % de ocupados y de trabajadores de limpieza en sectores en cuarentena
tab cuarentena trimestre if OCI == 1 [iw = FEX_C], col nofreq
tab cuarentena trimestre if trab_limpieza == 1 [iw = FEX_C], col nofreq

*==============================================================================
* 5. Análisis mensual según los cambios normativos
*==============================================================================
use "$root/geih_colombia_2020_q1q2.dta", clear

* ocupados y trabajadores de limpieza (personas, expandidos) por mes
tabstat FEX_C if OCI == 1, by(mes_n) stat(sum) format(%14.0fc)
tabstat FEX_C if trab_limpieza == 1, by(mes_n) stat(sum) format(%14.0fc)

* trabajadores de limpieza por sector y mes
tab sector mes_n if trab_limpieza == 1 [iw = FEX_C], col nofreq

* todos los sectores (secciones CIIU) por mes: ocupados y limpieza
tab seccion mes_n if OCI == 1 [iw = FEX_C], col nofreq
tab seccion mes_n if trab_limpieza == 1 [iw = FEX_C], col nofreq

* % de ocupados y de trabajadores de limpieza en sectores cerrados, según el
* decreto vigente cada mes
tab cuarentena_mes mes_n if OCI == 1 [iw = FEX_C], col nofreq
tab cuarentena_mes mes_n if trab_limpieza == 1 [iw = FEX_C], col nofreq

* trabajadores de limpieza según el régimen normativo
tab regimen if trab_limpieza == 1

* ocupados con empleo que trabajaron o no en la semana de referencia, por mes
tab trabajo_efectivo mes_n if OCI == 1 [iw = FEX_C], col nofreq
tab trabajo_efectivo mes_n if trab_limpieza == 1 [iw = FEX_C], col nofreq
