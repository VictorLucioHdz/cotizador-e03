% Taller 6 - Unificacion paso a paso
% Completa los tres predicados. Verifica con:  swipl -g run_tests -t halt pruebas.plt
% (o pega este archivo y pruebas.plt en SWISH y consulta  ?- run_tests.)

% requiere(Tipo, Documento): hechos del dominio
requiere(peligrosa, numero_un).
requiere(sobredimensionada, permiso).

% 1. mismo_puente(+E1, +E2): los dos embarques cruzan por el mismo puente.
%    Un embarque es  embarque(Id, PesoKg, Tipo, Puente, Documentos)  y Documentos es una lista.
%    Sin  ==  ni  =  en el cuerpo: que lo diga el patron de la cabeza.
mismo_puente(embarque(_, _, _, P, _), embarque(_, _, _, P, _)).

% 2. falta(+Embarque, -Doc): el embarque requiere el documento Doc y no lo trae.
falta(embarque(_, _, Tipo, _, Docs), Doc) :-
    requiere(Tipo, Doc),
    \+ member(Doc, Docs).

% 3. aplica_descuento(+PesoKg, +Descuento): Descuento es  descuento(UmbralKg, Pct, Criterio)
%    con Criterio  a_partir_de  (el umbral exacto si cuenta) o  mas_de  (no cuenta).
%    Dos clausulas, una por criterio. Sin  ->  ni  ;
aplica_descuento(Peso, descuento(U, _, a_partir_de)) :- Peso >= U.
aplica_descuento(Peso, descuento(U, _, mas_de)) :- Peso > U.
