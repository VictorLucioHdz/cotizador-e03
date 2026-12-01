:- consult(variante).

cotizar(E, error(Id, Motivo)) :-
    E = embarque(Id, _, _, _, _, _, _),
    once(rechazo(E, Motivo)),
    !.
cotizar(E, ok(Id, C)) :-
    E = embarque(Id, _, _, _, _, _, _),
    \+ rechazo(E, _),
    calcular(E, C).

% Rechazos en el orden del enunciado
rechazo(embarque(_, Peso, _, _, _, _, _), peso_invalido) :-
    Peso =< 0.
rechazo(embarque(_, _, Dist, _, _, _, _), distancia_invalida) :-
    Dist =< 0.
rechazo(embarque(_, _, _, Tipo, _, _, _), tipo_desconocido) :-
    \+ recargo(Tipo, _, _).
rechazo(embarque(_, _, _, _, Puente, _, _), puente_desconocido) :-
    \+ cuota_puente(Puente, _).
rechazo(embarque(_, _, _, peligrosa, _, none, _), falta_numero_un).
rechazo(embarque(_, _, _, sobredimensionada, _, _, none), falta_permiso).
rechazo(embarque(_, Peso, _, Tipo, _, _, _), excede_peso_maximo) :-
    Tipo \== sobredimensionada,
    peso_maximo(Max),
    Peso > Max.

% Redondeo y descuento
pct(Monto, P, R) :-
    R is (Monto * P + 50) // 100.

aplica_descuento(Peso) :-
    descuento(Umbral, _, a_partir_de),
    Peso >= Umbral.
aplica_descuento(Peso) :-
    descuento(Umbral, _, mas_de),
    Peso > Umbral.

% El corte evita probar la clausula de descuento 0 si ya aplico
monto_descuento(Peso, Bruto, D) :-
    aplica_descuento(Peso),
    !,
    descuento(_, P, _),
    pct(Bruto, P, D).
monto_descuento(_, _, 0).

% Recargos, minimo y cotizacion
base_monto(flete, Flete, _, Flete).
base_monto(subtotal, Flete, Cuota, Subtotal) :-
    Subtotal is Flete + Cuota.

calcular_recargo(Tipo, Flete, Cuota, Recargo) :-
    base_recargo(BaseTipo),
    base_monto(BaseTipo, Flete, Cuota, Base),
    recargo(Tipo, Pct, Fija),
    pct(Base, Pct, PRec),
    Recargo is PRec + Fija.

calcular(embarque(_, Peso, Dist, Tipo, Puente, _, _), cotizacion(Bruto, Desc, Flete, Cuota, Recargo, AjusteMinimo, Total)) :-
    tarifa_km(Tarifa),
    Bruto is Dist * Tarifa,
    monto_descuento(Peso, Bruto, Desc),
    Flete is Bruto - Desc,
    cuota_puente(Puente, Cuota),
    calcular_recargo(Tipo, Flete, Cuota, Recargo),
    Calc is Flete + Cuota + Recargo,
    minimo(Min),
    Total is max(Calc, Min),
    AjusteMinimo is Total - Calc.

% Caso base: lista vacia da 0 cotizados
cotizados([], 0).
cotizados([ok(_, _) | R], N) :-
    cotizados(R, N0),
    N is N0 + 1.
cotizados([error(_, _) | R], N) :-
    cotizados(R, N).

% Caso base: lista vacia da []
rechazados([], []).
rechazados([error(Id, Motivo) | R], [Id-Motivo | Resto]) :-
    rechazados(R, Resto).
rechazados([ok(_, _) | R], Resto) :-
    rechazados(R, Resto).

% Caso base: lista vacia suma 0
total([], 0).
total([ok(_, cotizacion(_, _, _, _, _, _, T)) | R], Suma) :-
    total(R, Suma0),
    Suma is Suma0 + T.
total([error(_, _) | R], Suma) :-
    total(R, Suma).

% Caso base: listas vacias suman 0 para el puente
suma_puente([], [], _, 0).
suma_puente([embarque(_, _, _, _, Puente, _, _) | Es], [ok(_, cotizacion(_, _, _, _, _, _, T)) | Rs], Puente, Suma) :-
    !,
    suma_puente(Es, Rs, Puente, Suma0),
    Suma is Suma0 + T.
suma_puente([_ | Es], [_ | Rs], Puente, Suma) :-
    suma_puente(Es, Rs, Puente, Suma).

resumen(Embarques, resumen(Cotizados, Rechazados, Total, PorPuente)) :-
    maplist(cotizar, Embarques, Resultados),
    cotizados(Resultados, Cotizados),
    rechazados(Resultados, Rechazados),
    total(Resultados, Total),
    findall(P-S, (cuota_puente(P, _), suma_puente(Embarques, Resultados, P, S)), PorPuente).