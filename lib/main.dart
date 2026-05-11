import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  await Supabase.initialize(
    url: 'https://mglnphodefmsmjkdriqz.supabase.co',
    anonKey:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Im1nbG5waG9kZWZtc21qa2RyaXF6Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3Nzg0OTcwMjYsImV4cCI6MjA5NDA3MzAyNn0.g0scxMAD5cyuxTKEDdYjIYJYxObthOahabU3sWo1H0o',
  );
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Inventário Supabase',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const InventarioPagina(),
    );
  }
}

class InventarioPagina extends StatefulWidget {
  const InventarioPagina({super.key});

  @override
  State<InventarioPagina> createState() => _InventarioPaginaState();
}

class _InventarioPaginaState extends State<InventarioPagina> {
  final SupabaseClient supabase = Supabase.instance.client;

  final TextEditingController _nomeController = TextEditingController();
  final TextEditingController _quantidadeController = TextEditingController();
  final TextEditingController _precoController = TextEditingController();

  Future<List<Map<String, dynamic>>> _fetchProdutos() async {
    return await supabase.from('produtos').select().order('id', ascending: true);
  }

  Future<void> _salvarProduto() async {
    final nome = _nomeController.text;
    final quantidade = int.tryParse(_quantidadeController.text) ?? 0;
    final precoTexto = _precoController.text.replaceAll(',', '.');
    final preco = double.tryParse(precoTexto) ?? 0.0;

    if (nome.isNotEmpty) {
      await supabase.from('produtos').insert({
        'nome': nome,
        'quantidade': quantidade,
        'preco': preco,
      });
      _nomeController.clear();
      _quantidadeController.clear();
      _precoController.clear();
      if (!mounted) return;
      setState(() {});
    }
  }

  Future<void> _incrementarQuantidade(int id, int quantidadeAtual) async {
    await supabase.from('produtos').update({
      'quantidade': quantidadeAtual + 1,
    }).eq('id', id);
    if (!mounted) return;
    setState(() {});
  }

  Future<void> _deletarProduto(int id) async {
    await supabase.from('produtos').delete().eq('id', id);
    if (!mounted) return;
    setState(() {});
  }

  @override
  void dispose() {
    _nomeController.dispose();
    _quantidadeController.dispose();
    _precoController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: const Text('Inventário'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                TextField(
                  controller: _nomeController,
                  decoration: const InputDecoration(labelText: 'Nome do Produto'),
                ),
                TextField(
                  controller: _quantidadeController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Quantidade'),
                ),
                TextField(
                  controller: _precoController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Preço (R\$)'),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: _salvarProduto,
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 50),
                  ),
                  child: const Text('Salvar'),
                ),
              ],
            ),
          ),
          const Divider(),
          Expanded(
            child: FutureBuilder<List<Map<String, dynamic>>>(
              future: _fetchProdutos(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(child: Text('Erro ao carregar dados: ${snapshot.error}'));
                }

                final produtos = snapshot.data ?? [];

                if (produtos.isEmpty) {
                  return const Center(child: Text('Nenhum produto cadastrado.'));
                }

                return ListView.builder(
                  itemCount: produtos.length,
                  itemBuilder: (context, index) {
                    final produto = produtos[index];
                    final double preco = (produto['preco'] as num).toDouble();
                    
                    // Desafio: Cor verde se preco > 100, senão vermelho
                    final Color precoCor = preco > 100.0 ? Colors.green : Colors.red;

                    return Card(
                      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                      child: ListTile(
                        title: Text(
                          produto['nome'],
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          'Qtd: ${produto['quantidade']} | Preço: R\$ ${preco.toStringAsFixed(2)}',
                          style: TextStyle(
                            color: precoCor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        onTap: () => _incrementarQuantidade(produto['id'], produto['quantidade']),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete, color: Colors.grey),
                          onPressed: () => _deletarProduto(produto['id']),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
