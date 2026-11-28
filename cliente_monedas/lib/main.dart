import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

const String baseUrl = 'http://localhost:8080';

void main() {
  runApp(const MonedasApp());
}

class MonedasApp extends StatelessWidget {
  const MonedasApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Cambio de Monedas',
      theme: ThemeData(
        colorSchemeSeed: Colors.indigo,
        useMaterial3: true,
      ),
      home: const LoginPage(),
    );
  }
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final usuarioController = TextEditingController();
  final claveController = TextEditingController();

  bool cargando = false;

  @override
  void dispose() {
    usuarioController.dispose();
    claveController.dispose();
    super.dispose();
  }

  Future<void> iniciarSesion() async {
    if (usuarioController.text.trim().isEmpty ||
        claveController.text.isEmpty) {
      mostrarMensaje('Ingresa el usuario y la contraseña.');
      return;
    }

    setState(() => cargando = true);

    try {
      final usuario =
          Uri.encodeComponent(usuarioController.text.trim());
      final clave =
          Uri.encodeComponent(claveController.text);

      final response = await http.get(
        Uri.parse(
          '$baseUrl/api/usuarios/login/$usuario/$clave',
        ),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final token = data['token'];

        if (token == null) {
          throw Exception('La respuesta no contiene un token.');
        }

        if (!mounted) return;

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => MonedasPage(token: token.toString()),
          ),
        );
      } else {
        throw Exception(
          'Error al iniciar sesión: ${response.statusCode}',
        );
      }
    } catch (e) {
      mostrarMensaje(e.toString());
    } finally {
      if (mounted) {
        setState(() => cargando = false);
      }
    }
  }

  void mostrarMensaje(String mensaje) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mensaje)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(25),
          child: SizedBox(
            width: 400,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.currency_exchange,
                  size: 75,
                  color: Colors.indigo,
                ),
                const SizedBox(height: 20),
                const Text(
                  'Cambio de Monedas',
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 30),
                TextField(
                  controller: usuarioController,
                  decoration: const InputDecoration(
                    labelText: 'Usuario',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.person),
                  ),
                ),
                const SizedBox(height: 15),
                TextField(
                  controller: claveController,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Contraseña',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.lock),
                  ),
                ),
                const SizedBox(height: 25),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: cargando ? null : iniciarSesion,
                    child: cargando
                        ? const CircularProgressIndicator()
                        : const Text('Iniciar sesión'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class MonedasPage extends StatefulWidget {
  final String token;

  const MonedasPage({super.key, required this.token});

  @override
  State<MonedasPage> createState() => _MonedasPageState();
}

class _MonedasPageState extends State<MonedasPage> {
  List<dynamic> monedas = [];
  dynamic monedaSeleccionada;

  DateTime? fechaInicio;
  DateTime? fechaFin;

  List<dynamic> resultados = [];

  bool cargando = false;

  @override
  void initState() {
    super.initState();
    cargarMonedas();
  }

  Map<String, String> get headers => {
        'Authorization': 'Bearer ${widget.token}',
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      };

  Future<void> cargarMonedas() async {
    setState(() => cargando = true);

    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/monedas'),
        headers: headers,
      );

      if (response.statusCode != 200) {
        throw Exception(
          'Error al cargar monedas: ${response.statusCode}',
        );
      }

      final data = jsonDecode(response.body);

      if (data is! List) {
        throw Exception('La respuesta de monedas no es una lista.');
      }

      if (!mounted) return;

      setState(() {
        monedas = data;
        if (monedas.isNotEmpty) {
          monedaSeleccionada = monedas.first;
        }
      });
    } catch (e) {
      if (mounted) mensaje(e.toString());
    } finally {
      if (mounted) {
        setState(() => cargando = false);
      }
    }
  }

  Future<DateTime?> seleccionarFecha(DateTime? inicial) async {
    return showDatePicker(
      context: context,
      initialDate: inicial ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
  }

  String formatoFecha(DateTime? fecha) {
    if (fecha == null) return 'Seleccionar fecha';

    return '${fecha.year}-'
        '${fecha.month.toString().padLeft(2, '0')}-'
        '${fecha.day.toString().padLeft(2, '0')}';
  }

  Future<void> consultarPeriodo() async {
    if (monedaSeleccionada == null ||
        fechaInicio == null ||
        fechaFin == null) {
      mensaje('Selecciona una moneda y las dos fechas.');
      return;
    }

    if (fechaInicio!.isAfter(fechaFin!)) {
      mensaje('La fecha inicial no puede ser posterior a la final.');
      return;
    }

    setState(() {
      cargando = true;
      resultados = [];
    });

    try {
      final uri = Uri.parse(
        '$baseUrl/api/monedas/cambiosporperiodo',
      );

      final body = jsonEncode({
        'idMoneda': monedaSeleccionada['id'],
        'desde': formatoFecha(fechaInicio),
        'hasta': formatoFecha(fechaFin),
      });

      final response = await http.post(
        uri,
        headers: headers,
        body: body,
      );

      if (response.statusCode != 200) {
        throw Exception(
          'Error en la consulta: ${response.statusCode} '
          '${response.body}',
        );
      }

      final data = jsonDecode(response.body);

      if (!mounted) return;

      setState(() {
        resultados = data is List
            ? data
            : data == null
                ? []
                : [data];
      });

      if (resultados.isEmpty) {
        mensaje('No se encontraron cambios en ese período.');
      }
    } catch (e) {
      if (mounted) mensaje(e.toString());
    } finally {
      if (mounted) {
        setState(() => cargando = false);
      }
    }
  }

  void mensaje(String texto) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(texto)),
    );
  }

  Widget construirResultado(dynamic resultado) {
    final moneda = resultado['moneda'];

    final nombre = moneda is Map
        ? moneda['nombre']?.toString() ?? 'Moneda'
        : 'Moneda';

    final sigla = moneda is Map
        ? moneda['sigla']?.toString() ?? ''
        : '';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: const CircleAvatar(
          child: Icon(Icons.currency_exchange),
        ),
        title: Text('$nombre ($sigla)'),
        subtitle: Text(
          'Fecha: ${resultado['fecha'] ?? 'No disponible'}',
        ),
        trailing: Text(
          '${resultado['valor'] ?? ''}',
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Consulta de monedas'),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
      ),
      body: cargando && monedas.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const Text(
                  'Selecciona una moneda',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<dynamic>(
                  value: monedaSeleccionada,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    labelText: 'Moneda',
                  ),
                  items: monedas.map((moneda) {
                    return DropdownMenuItem<dynamic>(
                      value: moneda,
                      child: Text(
                        '${moneda['nombre']} (${moneda['sigla']})',
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                  }).toList(),
                  onChanged: (valor) {
                    setState(() {
                      monedaSeleccionada = valor;
                      resultados = [];
                    });
                  },
                ),
                const SizedBox(height: 25),
                const Text(
                  'Período de consulta',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () async {
                    final fecha = await seleccionarFecha(fechaInicio);
                    if (fecha != null) {
                      setState(() => fechaInicio = fecha);
                    }
                  },
                  icon: const Icon(Icons.calendar_today),
                  label: Text('Desde: ${formatoFecha(fechaInicio)}'),
                ),
                OutlinedButton.icon(
                  onPressed: () async {
                    final fecha = await seleccionarFecha(fechaFin);
                    if (fecha != null) {
                      setState(() => fechaFin = fecha);
                    }
                  },
                  icon: const Icon(Icons.calendar_month),
                  label: Text('Hasta: ${formatoFecha(fechaFin)}'),
                ),
                const SizedBox(height: 15),
                FilledButton.icon(
                  onPressed: cargando ? null : consultarPeriodo,
                  icon: const Icon(Icons.search),
                  label: const Text('Consultar cambios'),
                ),
                if (cargando)
                  const Padding(
                    padding: EdgeInsets.all(15),
                    child: Center(
                      child: CircularProgressIndicator(),
                    ),
                  ),
                const SizedBox(height: 25),
                const Text(
                  'Resultados',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                if (resultados.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(20),
                    child: Text(
                      'No hay resultados para mostrar.',
                      textAlign: TextAlign.center,
                    ),
                  )
                else
                  ...resultados.map(construirResultado),
              ],
            ),
    );
  }
}