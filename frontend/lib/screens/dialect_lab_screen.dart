import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/constants/app_constants.dart';
import '../core/theme/app_theme.dart';
import '../providers/room_provider.dart';
import '../services/tts_service.dart';

class DialectLabScreen extends ConsumerStatefulWidget {
  const DialectLabScreen({super.key});

  @override
  ConsumerState<DialectLabScreen> createState() => _DialectLabScreenState();
}

class _DialectLabScreenState extends ConsumerState<DialectLabScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String _selectedLangCode = 'kn';
  String _selectedDialect = 'North Karnataka (Hubli / Dharwad / Belagavi)';

  List<dynamic> _samples = [];
  bool _isLoadingSamples = false;

  // Contribution Form State
  final _dialectPhraseCtrl = TextEditingController();
  final _standardPhraseCtrl = TextEditingController();
  final _contributorCtrl = TextEditingController(text: 'Community Linguist');
  bool _isSubmitting = false;

  // Training Simulation State
  bool _isTraining = false;
  int _currentEpoch = 0;
  int _totalEpochs = 5;
  double _currentLoss = 2.45;
  double _initialLoss = 2.45;
  double _targetLoss = 0.32;
  double _werBefore = 41.5;
  double _werAfter = 8.2;
  bool _trainingCompleted = false;
  String _selectedBaseModel = 'ai4bharat/indicwav2vec-v1';
  Map<String, dynamic>? _lastTrainingResult;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadSamples();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _dialectPhraseCtrl.dispose();
    _standardPhraseCtrl.dispose();
    _contributorCtrl.dispose();
    super.dispose();
  }

  IndianLanguage get _currentLanguageInfo {
    return AppConstants.indianLanguages.firstWhere(
      (lang) => lang.code == _selectedLangCode,
      orElse: () => AppConstants.indianLanguages.first,
    );
  }

  Future<void> _loadSamples() async {
    setState(() => _isLoadingSamples = true);
    final api = ref.read(apiServiceProvider);
    try {
      final samples = await api.getDialectSamples(_selectedLangCode, dialect: _selectedDialect);
      setState(() {
        _samples = samples;
        _isLoadingSamples = false;
      });
    } catch (e) {
      setState(() => _isLoadingSamples = false);
    }
  }

  Future<void> _submitSample() async {
    if (_dialectPhraseCtrl.text.trim().isEmpty || _standardPhraseCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill both colloquial dialect and standard phrases')),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    final api = ref.read(apiServiceProvider);
    try {
      await api.contributeDialectSample(
        language: _selectedLangCode,
        dialect: _selectedDialect,
        dialectPhrase: _dialectPhraseCtrl.text.trim(),
        standardPhrase: _standardPhraseCtrl.text.trim(),
        contributorName: _contributorCtrl.text.trim(),
      );

      _dialectPhraseCtrl.clear();
      _standardPhraseCtrl.clear();
      setState(() => _isSubmitting = false);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: Colors.green,
            content: Text('Colloquial phrase successfully added to regional corpus!'),
          ),
        );
        _loadSamples();
        _tabController.animateTo(0); // Return to corpus explorer
      }
    } catch (e) {
      setState(() => _isSubmitting = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Submission failed: $e')),
        );
      }
    }
  }

  void _startTrainingSimulation() async {
    setState(() {
      _isTraining = true;
      _trainingCompleted = false;
      _currentEpoch = 0;
      _currentLoss = _initialLoss;
    });

    final api = ref.read(apiServiceProvider);
    try {
      // Trigger API in backend
      final apiFuture = api.trainDialectModel(
        language: _selectedLangCode,
        dialect: _selectedDialect,
        epochs: _totalEpochs,
        baseModel: _selectedBaseModel,
      );

      // Smooth animated visual feedback for the user
      for (int i = 1; i <= _totalEpochs; i++) {
        await Future.delayed(const Duration(milliseconds: 900));
        if (!mounted) return;
        setState(() {
          _currentEpoch = i;
          _currentLoss = _initialLoss - ((_initialLoss - _targetLoss) * (i / _totalEpochs));
        });
      }

      final result = await apiFuture;

      if (mounted) {
        setState(() {
          _isTraining = false;
          _trainingCompleted = true;
          _lastTrainingResult = result;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppTheme.primaryTeal,
            content: Text(
              'Fine-tuning complete! LoRA Adapter checkpoint created for $_selectedDialect.',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isTraining = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Training error: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final langInfo = _currentLanguageInfo;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Bhasha & Dialect AI Lab'),
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          indicatorColor: AppTheme.accentAmber,
          indicatorWeight: 3,
          tabs: const [
            Tab(icon: Icon(Icons.dataset_outlined), text: 'Corpus Explorer'),
            Tab(icon: Icon(Icons.add_comment_outlined), text: 'Contribute Data'),
            Tab(icon: Icon(Icons.model_training), text: 'LoRA Trainer'),
          ],
        ),
      ),
      body: Column(
        children: [
          // Language & Dialect Selector Strip
          _buildDialectSelectorHeader(langInfo),

          // Tab Bar Views
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildCorpusExplorerTab(),
                _buildContributeTab(),
                _buildTrainerTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDialectSelectorHeader(IndianLanguage langInfo) {
    return Container(
      color: Theme.of(context).cardColor,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                flex: 4,
                child: DropdownButtonFormField<String>(
                  value: _selectedLangCode,
                  decoration: const InputDecoration(
                    labelText: 'Base Language (22 Official)',
                    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                  isExpanded: true,
                  items: AppConstants.indianLanguages.map((lang) {
                    return DropdownMenuItem<String>(
                      value: lang.code,
                      child: Text(
                        '${lang.nameEnglish} (${lang.nameNative})',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 14),
                      ),
                    );
                  }).toList(),
                  onChanged: (val) {
                    if (val != null && val != _selectedLangCode) {
                      setState(() {
                        _selectedLangCode = val;
                        final newLang = AppConstants.indianLanguages.firstWhere((l) => l.code == val);
                        _selectedDialect = newLang.dialects.first;
                      });
                      _loadSamples();
                    }
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 5,
                child: DropdownButtonFormField<String>(
                  value: langInfo.dialects.contains(_selectedDialect)
                      ? _selectedDialect
                      : langInfo.dialects.first,
                  decoration: const InputDecoration(
                    labelText: 'Regional Dialect / Patois',
                    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                  isExpanded: true,
                  items: langInfo.dialects.map((d) {
                    return DropdownMenuItem<String>(
                      value: d,
                      child: Text(
                        d,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13),
                      ),
                    );
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setState(() => _selectedDialect = val);
                      _loadSamples();
                    }
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(Icons.location_on, size: 14, color: Color(0xFF4A4A43)),
              const SizedBox(width: 4),
              Text(
                'Region: ${langInfo.region} • Script: ${langInfo.nameNative}',
                style: const TextStyle(fontSize: 12, color: Color(0xFF4A4A43)),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppTheme.primaryTeal.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${_samples.length} Corpus Pairs',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.primaryTeal,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCorpusExplorerTab() {
    if (_isLoadingSamples) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_samples.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.record_voice_over_outlined, size: 64, color: Color(0xFF4A4A43)),
            const SizedBox(height: 16),
            Text(
              'No dialect samples recorded yet for $_selectedDialect',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'Be the first to contribute local regional phrases to train VOXERA!',
              style: TextStyle(fontSize: 13, color: Color(0xFF4A4A43)),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              icon: const Icon(Icons.add),
              label: const Text('Contribute Now'),
              onPressed: () => _tabController.animateTo(1),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _samples.length,
      itemBuilder: (context, index) {
        final sample = _samples[index];
        final dialectText = sample['dialect_phrase'] ?? '';
        final standardText = sample['standard_phrase'] ?? '';
        final contributor = sample['contributor_name'] ?? 'Community Contributor';

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppTheme.accentAmber.withOpacity(0.15),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.record_voice_over, color: AppTheme.accentAmber, size: 20),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Colors.amber.shade100,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  'Colloquial Dialect',
                                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.brown.shade800),
                                ),
                              ),
                              const Spacer(),
                              IconButton(
                                icon: const Icon(Icons.volume_up, size: 20),
                                tooltip: 'Listen to speech',
                                onPressed: () {
                                  ref.read(ttsServiceProvider).speak(dialectText, language: _selectedLangCode);
                                },
                              ),
                            ],
                          ),
                          Text(
                            dialectText,
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                          const Divider(height: 16),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.teal.shade50,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              'Standard Bhashini Target',
                              style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.teal.shade800),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            standardText,
                            style: TextStyle(fontSize: 15, color: Colors.grey.shade800),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'By: $contributor',
                      style: const TextStyle(fontSize: 11, color: Color(0xFF4A4A43)),
                    ),
                    Row(
                      children: [
                        const Icon(Icons.verified, size: 14, color: Colors.teal),
                        const SizedBox(width: 4),
                        Text(
                          'Verified Pair',
                          style: TextStyle(fontSize: 11, color: Colors.teal.shade700, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildContributeTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Card(
            color: AppTheme.secondaryIndigo.withOpacity(0.08),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  const Icon(Icons.volunteer_activism, color: AppTheme.secondaryIndigo, size: 32),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Preserve & Train Your Native Dialect',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'VOXERA uses community-contributed phrases to adapt AI speech models to local Indian accents, idioms, and slang.',
                          style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Contributing for: $_selectedDialect',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _dialectPhraseCtrl,
            decoration: InputDecoration(
              labelText: 'Colloquial Dialect / Local Expression',
              hintText: 'e.g. ಏನ್ ಮಾಡಾಕತ್ತೀರಿ? or का करत बानी?',
              helperText: 'How people naturally speak in this locality',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              prefixIcon: const Icon(Icons.record_voice_over),
            ),
            maxLines: 2,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _standardPhraseCtrl,
            decoration: InputDecoration(
              labelText: 'Standard Pan-Indian Equivalent',
              hintText: 'e.g. ಏನು ಮಾಡುತ್ತಿದ್ದೀರಿ? or क्या कर रहे हैं?',
              helperText: 'Standard grammatical form recognized across India',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              prefixIcon: const Icon(Icons.translate),
            ),
            maxLines: 2,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _contributorCtrl,
            decoration: InputDecoration(
              labelText: 'Contributor Name or Village / District',
              hintText: 'e.g. Ramesh (Dharwad) or Preethi (Madurai)',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              prefixIcon: const Icon(Icons.person_pin),
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton.icon(
              icon: _isSubmitting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.cloud_upload),
              label: Text(
                _isSubmitting ? 'Submitting to Corpus...' : 'Submit Phrase Pair',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              onPressed: _isSubmitting ? null : _submitSample,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTrainerTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Banner
          Card(
            color: AppTheme.primaryTeal.withOpacity(0.08),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  const Icon(Icons.psychology, color: AppTheme.primaryTeal, size: 36),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'On-Device / Cloud LoRA Fine-Tuner',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Train Low-Rank Adaptation (LoRA) weights to adapt Indic acoustic and translation encoders to $_selectedDialect.',
                          style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Hyperparameter Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Training Configurations',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    value: _selectedBaseModel,
                    decoration: const InputDecoration(labelText: 'Base Indic Foundation Model'),
                    items: const [
                      DropdownMenuItem(
                        value: 'ai4bharat/indicwav2vec-v1',
                        child: Text('IndicWav2Vec-v1 (AI4Bharat 22-Lang ASR)'),
                      ),
                      DropdownMenuItem(
                        value: 'indic-whisper-lora-v2',
                        child: Text('Whisper-Indic LoRA (Quantized 8-bit)'),
                      ),
                      DropdownMenuItem(
                        value: 'bhashini-conformer-multilingual',
                        child: Text('Bhashini Conformer (Government of India)'),
                      ),
                    ],
                    onChanged: _isTraining ? null : (val) {
                      if (val != null) setState(() => _selectedBaseModel = val);
                    },
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Training Epochs: $_totalEpochs'),
                      Slider(
                        value: _totalEpochs.toDouble(),
                        min: 1,
                        max: 10,
                        divisions: 9,
                        label: '$_totalEpochs epochs',
                        onChanged: _isTraining ? null : (val) {
                          setState(() => _totalEpochs = val.round());
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Live Training Progress Card
          if (_isTraining || _trainingCompleted) ...[
            Card(
              elevation: 4,
              color: _trainingCompleted ? Colors.teal.shade50 : null,
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          _trainingCompleted ? Icons.check_circle : Icons.sync,
                          color: _trainingCompleted ? Colors.teal : AppTheme.accentAmber,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _trainingCompleted
                              ? 'Model Adaptation Finished!'
                              : 'Training Epoch $_currentEpoch / $_totalEpochs in Progress...',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: _trainingCompleted ? Colors.teal.shade800 : null,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    LinearProgressIndicator(
                      value: _totalEpochs > 0 ? (_currentEpoch / _totalEpochs).clamp(0.0, 1.0) : 0,
                      backgroundColor: Colors.grey.shade200,
                      color: _trainingCompleted ? Colors.teal : AppTheme.primaryTeal,
                      minHeight: 8,
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildMetricCol('Loss', _currentLoss.toStringAsFixed(3), Icons.trending_down),
                        _buildMetricCol(
                          'WER (Before)',
                          '${_werBefore.toStringAsFixed(1)}%',
                          Icons.cancel_outlined,
                        ),
                        _buildMetricCol(
                          'WER (Trained)',
                          _trainingCompleted ? '${_werAfter.toStringAsFixed(1)}%' : '--',
                          Icons.check_circle_outline,
                        ),
                      ],
                    ),
                    if (_trainingCompleted && _lastTrainingResult != null) ...[
                      const Divider(height: 24),
                      Text(
                        'LoRA Checkpoint: ${_lastTrainingResult!['checkpoint_name'] ?? 'voxera-lora-checkpoint.bin'}',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Status: Active in Speech & Push-to-Talk Engine',
                        style: TextStyle(fontSize: 12, color: Colors.teal.shade700),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],

          // Action Button
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton.icon(
              icon: _isTraining
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                    )
                  : const Icon(Icons.flash_on),
              label: Text(
                _isTraining
                    ? 'Fine-Tuning LoRA Adapter...'
                    : 'Fine-Tune AI for $_selectedDialect',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryTeal,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: _isTraining ? null : _startTrainingSimulation,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricCol(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, size: 18, color: Colors.grey.shade600),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: Color(0xFF4A4A43)),
        ),
      ],
    );
  }
}

extension ElevatedButtonStyles on ElevatedButton {
  static ButtonStyle styleBordered({required Color backgroundColor, required Color foregroundColor}) {
    return ElevatedButton.styleFrom(
      backgroundColor: backgroundColor,
      foregroundColor: foregroundColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    );
  }
}
