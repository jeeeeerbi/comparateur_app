import 'package:flutter/material.dart';
import 'package:device_preview/device_preview.dart';
import 'package:flutter/foundation.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

void main() {
  runApp(
    DevicePreview(
      enabled: !kReleaseMode,
      builder: (context) => const ComparateurApp(),
    ),
  );
}

class ComparateurApp extends StatelessWidget {
  const ComparateurApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: DevicePreview.locale(context),
      builder: DevicePreview.appBuilder,
      useInheritedMediaQuery: true,
      title: 'Comparateur Pro',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF6C63FF),
          primary: const Color(0xFF6C63FF),
          secondary: const Color(0xFF2A2D3E),
        ),
        scaffoldBackgroundColor: const Color(0xFFF3F4F8),
        fontFamily: 'Roboto',
      ),
      home: const PageRecherche(),
    );
  }
}

class PageRecherche extends StatefulWidget {
  const PageRecherche({super.key});

  @override
  State<PageRecherche> createState() => _PageRechercheState();
}

class _PageRechercheState extends State<PageRecherche> {
  final TextEditingController _ctrlModele = TextEditingController();
  final TextEditingController _ctrlStockage = TextEditingController();
  final TextEditingController _ctrlCouleur = TextEditingController();

  List<dynamic> produits = [];
  bool chargement = false;
  String messageErreur = "";

  Future<void> _ouvrirLeSiteWeb(String lienDuProduit) async {
    if (lienDuProduit.isEmpty) return;
    final Uri url = Uri.parse(lienDuProduit);
    try {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Erreur lien : $e"), backgroundColor: Colors.red));
      }
    }
  }

  Future<void> lancerRecherche() async {
    if (_ctrlModele.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text("⚠️ Hey ! Le nom du téléphone est vide."), 
          behavior: SnackBarBehavior.floating,
          backgroundColor: Colors.deepPurple,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        )
      );
      return;
    }
    FocusScope.of(context).unfocus();

    setState(() {
      chargement = true;
      produits = [];
      messageErreur = "";
    });

    String query = "${_ctrlModele.text} ${_ctrlStockage.text} ${_ctrlCouleur.text}".trim();
    query = query.replaceAll(RegExp(r'\s+'), ' ');
    final url = Uri.parse('http://127.0.0.1:5000/recherche?q=$query');

    try {
      final reponse = await http.get(url);
      if (reponse.statusCode == 200) {
        setState(() {
          produits = json.decode(reponse.body);
          chargement = false;
        });
      } else {
        setState(() {
          messageErreur = "Oups ! Le serveur fait la tête (${reponse.statusCode})";
          chargement = false;
        });
      }
    } catch (e) {
      setState(() {
        messageErreur = "Le Robot ne répond pas.\n Vérifie 'python api.py' 🤖";
        chargement = false;
      });
    }
  }

  Color _couleurMagasin(String magasin) {
    if (magasin.toLowerCase().contains('mytek')) return const Color(0xFF1A73E8);
    if (magasin.toLowerCase().contains('tunisia')) return const Color(0xFFE84C3D);
    if (magasin.toLowerCase().contains('space')) return const Color(0xFF8E44AD);
    return Colors.grey;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          // --- HEADER DESIGN (MODIFIÉ) ---
          Container(
            padding: const EdgeInsets.only(top: 60, left: 20, right: 20, bottom: 30),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF4A00E0), Color(0xFF8E2DE2)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(40),
                bottomRight: Radius.circular(40),
              ),
              boxShadow: [
                BoxShadow(color: Colors.black26, blurRadius: 20, offset: Offset(0, 10))
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.rocket_launch, color: Colors.white, size: 28),
                    SizedBox(width: 10),
                    // ICI : J'ai enlevé "AI" comme demandé
                    Text(
                      "COMPARATOR PRO", 
                      style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900, letterSpacing: 1.5)
                    ),
                  ],
                ),
                const SizedBox(height: 25),
                Container(
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white.withOpacity(0.3)),
                  ),
                  child: Column(
                    children: [
                      _buildModernInput(_ctrlModele, "Modèle (ex: iPhone 15)", Icons.smartphone_rounded),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(child: _buildModernInput(_ctrlStockage, "Stockage", Icons.sd_storage_rounded)),
                          const SizedBox(width: 10),
                          Expanded(child: _buildModernInput(_ctrlCouleur, "Couleur", Icons.palette_rounded)),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 55,
                  child: ElevatedButton(
                    onPressed: chargement ? null : lancerRecherche,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: const Color(0xFF4A00E0),
                      elevation: 5,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                    ),
                    child: chargement 
                      ? const CircularProgressIndicator(color: Color(0xFF4A00E0)) 
                      : const Text("LANCER LA RECHERCHE 🚀", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  ),
                )
              ],
            ),
          ),
          
          Expanded(
            child: Container(
              color: const Color(0xFFF3F4F8),
              child: messageErreur.isNotEmpty
                  ? Center(child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.error_outline, size: 60, color: Colors.redAccent),
                        const SizedBox(height: 10),
                        Text(messageErreur, style: const TextStyle(color: Colors.redAccent, fontSize: 16)),
                      ],
                    ))
                  : produits.isEmpty && !chargement
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.search, size: 80, color: Colors.grey.shade300),
                              const SizedBox(height: 10),
                              Text("En attente de vos ordres...", style: TextStyle(color: Colors.grey.shade500, fontSize: 16)),
                            ],
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(20, 20, 20, 80),
                          itemCount: produits.length,
                          itemBuilder: (context, index) {
                            final p = produits[index];
                            
                            return TweenAnimationBuilder(
                              tween: Tween<double>(begin: 0, end: 1),
                              duration: Duration(milliseconds: 400 + (index * 100)),
                              curve: Curves.easeOutBack,
                              builder: (context, double val, child) {
                                return Transform.translate(
                                  offset: Offset(0, 50 * (1 - val)),
                                  child: Opacity(
                                    // CORRECTION ICI : On limite la valeur entre 0.0 et 1.0
                                    opacity: val.clamp(0.0, 1.0),
                                    child: child,
                                  ),
                                );
                              },
                              child: index == 0 
                                ? _buildWinnerCard(p)
                                : CarteProInteractive(
                                    produit: p, 
                                    couleurMagasin: _couleurMagasin(p['magasin']), 
                                    onTap: () => _ouvrirLeSiteWeb(p['lien'])
                                  ),
                            );
                          },
                        ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModernInput(TextEditingController ctrl, String hint, IconData icon) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2))],
      ),
      child: TextField(
        controller: ctrl,
        style: const TextStyle(color: Colors.black87),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(color: Colors.grey.shade400),
          prefixIcon: Icon(icon, color: const Color(0xFF8E2DE2)),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 15),
        ),
      ),
    );
  }

  Widget _buildWinnerCard(dynamic p) {
    return Container(
      margin: const EdgeInsets.only(bottom: 25),
      padding: const EdgeInsets.all(25),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFD700), Color(0xFFFFA500)],
          begin: Alignment.topLeft, end: Alignment.bottomRight
        ),
        borderRadius: BorderRadius.circular(25),
        boxShadow: [
          BoxShadow(color: Colors.orange.withOpacity(0.4), blurRadius: 20, offset: const Offset(0, 10))
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.emoji_events_rounded, color: Colors.white, size: 30),
              const SizedBox(width: 10),
              const Text("MEILLEURE OFFRE", style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 18, letterSpacing: 1)),
            ],
          ),
          const SizedBox(height: 15),
          Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.95),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              children: [
                Text(p['magasin'].toString().toUpperCase(), style: TextStyle(color: _couleurMagasin(p['magasin']), fontWeight: FontWeight.w900, fontSize: 14)),
                const SizedBox(height: 5),
                Text(p['nom'], textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, height: 1.2)),
                const SizedBox(height: 10),
                Text(p['prix'], style: const TextStyle(color: Colors.green, fontWeight: FontWeight.w900, fontSize: 32)),
                const SizedBox(height: 15),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => _ouvrirLeSiteWeb(p['lien']), 
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.black,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))
                    ),
                    child: const Text("PROFITER DE L'OFFRE 🔥", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                  ),
                )
              ],
            ),
          )
        ],
      ),
    );
  }
}

class CarteProInteractive extends StatefulWidget {
  final dynamic produit;
  final Color couleurMagasin;
  final VoidCallback onTap;

  const CarteProInteractive({
    super.key, 
    required this.produit, 
    required this.couleurMagasin, 
    required this.onTap
  });

  @override
  State<CarteProInteractive> createState() => _CarteProInteractiveState();
}

class _CarteProInteractiveState extends State<CarteProInteractive> {
  bool isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => isHovered = true),
      onExit: (_) => setState(() => isHovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutQuint,
          margin: EdgeInsets.only(bottom: 15, left: isHovered ? 0 : 5, right: isHovered ? 0 : 5),
          padding: const EdgeInsets.all(20),
          transform: isHovered ? Matrix4.identity().scaled(1.02) : Matrix4.identity(),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: isHovered 
                ? Border.all(color: const Color(0xFF8E2DE2), width: 2)
                : Border.all(color: Colors.transparent, width: 0),
            boxShadow: [
              BoxShadow(
                color: isHovered ? const Color(0xFF8E2DE2).withOpacity(0.2) : Colors.black.withOpacity(0.05),
                blurRadius: isHovered ? 20 : 10,
                offset: const Offset(0, 5),
              )
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: widget.couleurMagasin.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.smartphone_rounded, color: widget.couleurMagasin, size: 26),
              ),
              const SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: widget.couleurMagasin.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8)
                          ),
                          child: Text(widget.produit['magasin'], style: TextStyle(color: widget.couleurMagasin, fontWeight: FontWeight.bold, fontSize: 11)),
                        ),
                        if (isHovered) 
                          const Icon(Icons.arrow_outward_rounded, size: 18, color: Colors.purple)
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      widget.produit['nom'], 
                      maxLines: isHovered ? null : 1,
                      overflow: isHovered ? TextOverflow.visible : TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF2D3436))
                    ),
                    const SizedBox(height: 5),
                    Text(
                      widget.produit['prix'], 
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18, color: Color(0xFF27AE60))
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}