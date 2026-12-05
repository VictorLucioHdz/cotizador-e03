:- consult(variante).

% rechazo(+Embarque, -Motivo): una clausula por motivo, en el orden del enunciado
rechazo(embarque(_, Peso, _, _, _, _, _), peso_invalido) :- Peso =< 0.
rechazo(embarque(_, _, Dist, _, _, _, _), distancia_invalida) :- Dist =< 0.
rechazo(embarque(_, _, _, Tipo, _, _, _), tipo_desconocido) :- \+ recargo(Tipo, _, _).
rechazo(embarque(_, _, _, _, Puente, _, _), puente_desconocido) :- \+ cuota_puente(Puente, _).
rechazo(embarque(_, _, _, peligrosa, _, none, _), falta_numero_un).
rechazo(embarque(_, _, _, sobredimensionada, _, _, none), falta_permiso).
rechazo(embarque(_, Peso, _, Tipo, _, _, _), excede_peso_maximo) :-
    Tipo \== sobredimensionada,
    peso_maximo(Max),
    Peso > Max.

% pct(+Monto, +Porcentaje, -Resultado): redondeo entero
pct(Monto, P, R) :- R is (Monto * P + 50) // 100.

% aplica_descuento(+PesoKg)
aplica_descuento(Peso) :- descuento(Umbral, _, a_partir_de), Peso >= Umbral.
aplica_descuento(Peso) :- descuento(Umbral, _, mas_de), Peso > Umbral.

monto_descuento(Peso, Bruto, D) :-
    aplica_descuento(Peso), !,
    descuento(_, P, _),
    pct(Bruto, P, D).
monto_descuento(_, _, 0).

% base_para_recargo(+BaseTipo, +Flete, +Cuota, -Base)
base_para_recargo(flete, Flete, _, Flete) :- base_recargo(flete), !.
base_para_recargo(subtotal, Flete, Cuota, Base) :-
    base_recargo(subtotal),
    Base is Flete + Cuota.

% calcular(+Embarque, -Cotizacion)
calcular(embarque(_, Peso, Dist, Tipo, Puente, _, _),
         cotizacion(Bruto, Desc, Flete, Cuota, Recargo, Ajuste, Total)) :-
    tarifa_km(Tarifa),
    Bruto is Dist * Tarifa,
    monto_descuento(Peso, Bruto, Desc),
    Flete is Bruto - Desc,
    cuota_puente(Puente, Cuota),
    recargo(Tipo, PctRec, Fija),
    base_recargo(BaseTipo),
    base_para_recargo(BaseTipo, Flete, Cuota, Base),
    pct(Base, PctRec, RecVar),
    Recargo is RecVar + Fija,
    Calc is Flete + Cuota + Recargo,
    minimo(Min),
    Total is max(Calc, Min),
    Ajuste is Total - Calc.

% cotizar(+Embarque, -Resultado)
cotizar(E, error(Id, Motivo)) :-
    E = embarque(Id, _, _, _, _, _, _),
    once(rechazo(E, Motivo)), !.
cotizar(E, ok(Id, C)) :-
    E = embarque(Id, _, _, _, _, _, _),
    \+ rechazo(E, _),
    calcular(E, C).

% resumen(+Embarques, -Resumen): predicado recursivo propio sobre la lista del lote
% Caso base: lista vacia.
resumen([], resumen(0, [], 0, [comercio_mundial-0, colombia-0])).
resumen([E | Resto], resumen(Cotizados, Rechazados, Total, [comercio_mundial-CM, colombia-Col])) :-
    cotizar(E, R),
    resumen(Resto, resumen(Cot0, Rech0, Tot0, [comercio_mundial-CM0, colombia-Col0])),
    acumular(R, E, Cot0, Rech0, Tot0, CM0, Col0, Cotizados, Rechazados, Total, CM, Col).

acumular(error(Id, Motivo), _, Cot0, Rech0, Tot0, CM0, Col0,
         Cot0, [Id-Motivo | Rech0], Tot0, CM0, Col0).
acumular(ok(_, cotizacion(_, _, _, _, _, _, TotalEmb)), embarque(_, _, _, _, Puente, _, _),
         Cot0, Rech0, Tot0, CM0, Col0,
         Cotizados, Rech0, Total, CM, Col) :-
    Cotizados is Cot0 + 1,
    Total is Tot0 + TotalEmb,
    sumar_puente(Puente, TotalEmb, CM0, Col0, CM, Col).

sumar_puente(comercio_mundial, Monto, CM0, Col0, CM, Col0) :-
    CM is CM0 + Monto.
sumar_puente(colombia, Monto, CM0, Col0, CM0, Col) :-
    Col is Col0 + Monto.
