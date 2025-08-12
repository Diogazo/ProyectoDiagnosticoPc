/*
   servidor.pl
   -----------------
   Servidor HTTP en SWI‑Prolog que expone un sistema experto sencillo para
   diagnosticar problemas de PC. Incluye:
   - Base de conocimientos (hechos y reglas)
   - Motor de verificación (predicado verificar/1)
   - Endpoints HTTP (POST/GET) para diagnóstico
   - Servido del frontend (index.html) en '/'
*/
:- use_module(library(http/thread_httpd)).
:- use_module(library(http/http_dispatch)).
:- use_module(library(http/http_json)).
:- use_module(library(http/http_parameters)).
:- use_module(library(http/http_cors)).

% ====== BASE DE CONOCIMIENTOS ======
% Predicados dinámicos usados durante la sesión de diagnóstico.
:- dynamic si/1.
:- dynamic no/1.
:- dynamic sintoma/1.

% Hechos (sintomas)
sintoma(no_enciende).
sintoma(pantalla_azul).
sintoma(lentitud).
sintoma(reinicios_frecuentes).
sintoma(ruidos_extranos).
sintoma(sobrecalentamiento).
sintoma(no_hay_internet).
sintoma(ventilador_no_gira).
sintoma(error_disco).
sintoma(programas_se_cierran).

% Reglas: cada regla concluye un problema a partir de dos síntomas.
problema(fuente_danada) :- verificar(no_enciende), verificar(ventilador_no_gira).
problema(ram_defectuosa) :- verificar(pantalla_azul), verificar(reinicios_frecuentes).
problema(virus) :- verificar(lentitud), verificar(programas_se_cierran).
problema(ransomware) :- verificar(lentitud), verificar(no_hay_internet).
problema(disco_duro_fallando) :- verificar(error_disco), verificar(lentitud).
problema(tarjeta_grafica_fallando) :- verificar(pantalla_azul), verificar(ruidos_extranos).
problema(sobrecalentamiento_cpu) :- verificar(sobrecalentamiento), verificar(reinicios_frecuentes).
problema(phishing) :- verificar(no_hay_internet), verificar(programas_se_cierran).
problema(driver_incompatible) :- verificar(pantalla_azul), verificar(programas_se_cierran).
problema(polvo_en_componentes) :- verificar(sobrecalentamiento), verificar(lentitud).
problema(malware) :- verificar(lentitud), verificar(pantalla_azul).
problema(ventilador_danado) :- verificar(sobrecalentamiento), verificar(ventilador_no_gira).
problema(sector_danado_disco) :- verificar(error_disco), verificar(reinicios_frecuentes).
problema(fuente_potencia_baja) :- verificar(no_enciende), verificar(reinicios_frecuentes).
problema(software_corrupto) :- verificar(programas_se_cierran), verificar(pantalla_azul).

% ====== LOGICA ======
% verificar/1 es verdadero si el síntoma fue afirmado con si/1.
% Si el síntoma no ha sido mencionado, se fuerza el fallo para que
% la regla no se cumpla.
verificar(Sintoma) :- si(Sintoma).
verificar(Sintoma) :- \+ si(Sintoma), \+ no(Sintoma), fail.

% ====== ENDPOINTS HTTP ======
% /diagnostico        (POST)  -> JSON {sintomas:[...]}
% /diagnostico_rules  (GET)   -> ?sintomas=a,b,c
% /diagnostico_get    (GET)   -> prueba fija
% /test               (GET)   -> ping
% /                   (GET)   -> sirve index.html
:- http_handler(root(diagnostico), diagnostico_handler, []).
:- http_handler(root(test), test_handler, []).
:- http_handler(root(diagnostico_get), diagnostico_get_handler, []).
:- http_handler(root(diagnostico_rules), diagnostico_rules_get_handler, []).
:- http_handler(root(.), frontend_handler, []).

% Endpoint de prueba
test_handler(_Request) :-
    cors_enable,
    reply_json_dict(_{mensaje: "Servidor funcionando correctamente", estado: "ok"}).

% Endpoint GET para pruebas fijas (mantener para sanity-check)
diagnostico_get_handler(_Request) :-
    cors_enable,
    retractall(si(_)),
    retractall(no(_)),
    assertz(si(lentitud)),
    assertz(si(programas_se_cierran)),
    findall(S, si(S), SintomasActivos),
    (   problema(P) ->
        reply_json_dict(_{resultado: P, estado: "exito", sintomas: SintomasActivos})
    ;   reply_json_dict(_{resultado: "No se encontro problema", estado: "sin_diagnostico", sintomas: SintomasActivos})).

% Endpoint GET real que evalúa reglas a partir de query ?sintomas=a,b,c
diagnostico_rules_get_handler(Request) :-
    cors_enable,
    retractall(si(_)),
    retractall(no(_)),
    % Leer query param 'sintomas'
    (   http_parameters(Request, [ sintomas(SRaw, [optional(true), default('')]) ])
    ->  atom_string(SRaw, SAtomStr),
        ( SAtomStr == '' -> SintomasLista = []
        ;   split_string(SAtomStr, ',', ' ', Partes),
            maplist(atom_string, SintomasLista, Partes)
        )
    ;   SintomasLista = []
    ),
    incluir_sintomas(SintomasLista),
    findall(S, si(S), SintomasActivos),
    (   problema(P) ->
        reply_json_dict(_{resultado: P, estado: "exito", sintomas: SintomasActivos})
    ;   reply_json_dict(_{resultado: "No se encontro problema", estado: "sin_diagnostico", sintomas: SintomasActivos})).

% Handler para servir el frontend
frontend_handler(_Request) :-
    cors_enable,
    http_reply_file('index.html', [content_type('text/html')], _Request).

diagnostico_handler(Request) :-
    cors_enable,
    catch(
        http_read_json_dict(Request, Datos),
        _Error,
        (reply_json_dict(_{error: "Error al leer JSON", estado: "error"}), !)
    ),
    catch(
        procesar_diagnostico(Datos),
        _Error2,
        reply_json_dict(_{error: "Error en el procesamiento", estado: "error"})
    ).

% Orquesta el diagnóstico a partir del JSON recibido en POST.
procesar_diagnostico(Datos) :-
    retractall(si(_)),
    retractall(no(_)),
    (get_dict(sintomas, Datos, Sintomas) ->
        % Debug: mostrar qué síntomas se recibieron
        writeln('Síntomas recibidos del frontend:'),
        writeln(Sintomas),
        incluir_sintomas(Sintomas),
        findall(S, si(S), SintomasActivos),
        % Debug: mostrar qué síntomas están activos
        writeln('Síntomas activos después de incluir:'),
        writeln(SintomasActivos),
        % Debug: probar la función verificar directamente
        writeln('Probando verificar(no_enciende):'),
        (verificar(no_enciende) -> writeln('SI') ; writeln('NO')),
        writeln('Probando verificar(ventilador_no_gira):'),
        (verificar(ventilador_no_gira) -> writeln('SI') ; writeln('NO')),
        (problema(P) ->
            writeln('Problema encontrado:'),
            writeln(P),
            reply_json_dict(_{resultado: P, estado: "exito", sintomas: SintomasActivos})
        ;   writeln('No se encontró problema'),
            reply_json_dict(_{resultado: "No se encontro problema con los datos dados", estado: "sin_diagnostico", sintomas: SintomasActivos}))
    ;   reply_json_dict(_{error: "No se recibieron síntomas", estado: "error"})).

incluir_sintomas([]).
incluir_sintomas([S|Resto]) :-
    sintoma(S),
    assertz(si(S)),
    incluir_sintomas(Resto).
incluir_sintomas([S|Resto]) :-
    \+ sintoma(S),
    incluir_sintomas(Resto).

% ====== INICIO DEL SERVIDOR ======
% Arranca el servidor HTTP
start_server(Port) :-
    http_server(http_dispatch, [port(Port)]).

% Función para mantener el servidor ejecutándose
% Mantiene el servidor activo hasta Ctrl+C (para .bat)
keep_server_running :-
    writeln('Servidor ejecutándose... Presiona Ctrl+C para detener'),
    repeat,
    sleep(1),
    fail.
