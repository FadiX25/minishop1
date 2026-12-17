import 'package:flutter/material.dart';

import '../config/app_config.dart';
import '../data/customer_api_client.dart';
import '../data/review_state.dart';
import '../models/cart_item.dart';
import '../models/product.dart';
import 'rating_stars.dart';

class ReviewSubmissionCard extends StatefulWidget {
  final CartItem item;
  final String orderId;
  final String email;

  const ReviewSubmissionCard({
    super.key,
    required this.item,
    required this.orderId,
    required this.email,
  });

  @override
  State<ReviewSubmissionCard> createState() => _ReviewSubmissionCardState();
}

class _ReviewSubmissionCardState extends State<ReviewSubmissionCard> {
  final _commentController = TextEditingController();
  int _rating = 0;
  bool _sending = false;
  bool _sent = false;
  String? _error;

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_rating == 0 || _sending) return;
    setState(() {
      _sending = true;
      _error = null;
    });
    final client = CustomerApiClient(endpoint: AppConfig.customerApiUrl);
    try {
      await client.saveReview(
        orderId: widget.orderId,
        productId: widget.item.product.id,
        email: widget.email,
        rating: _rating,
        comment: _commentController.text,
      );
      reviewStore.add(
        widget.item.product.id,
        ProductReview(
          rating: _rating,
          comment: _commentController.text.trim(),
          createdAt: DateTime.now(),
          orderId: widget.orderId,
        ),
      );
      if (mounted) setState(() => _sent = true);
    } on CustomerApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      client.close();
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: _sent
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [const Icon(Icons.verified_rounded, color: Colors.green), const SizedBox(width: 10), Expanded(child: Text('Votre avis est publié pour ${widget.item.product.title}.'))]),
                  const SizedBox(height: 8),
                  RatingStars(rating: _rating.toDouble()),
                  if (_commentController.text.trim().isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(_commentController.text.trim()),
                  ],
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(widget.item.product.title, style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 8),
                  Wrap(
                    children: List.generate(5, (index) => IconButton(
                      tooltip: '${index + 1} etoiles',
                      onPressed: _sending ? null : () => setState(() => _rating = index + 1),
                      icon: Icon(index < _rating ? Icons.star_rounded : Icons.star_outline_rounded),
                      color: Colors.amber.shade700,
                    )),
                  ),
                  TextField(
                    controller: _commentController,
                    enabled: !_sending,
                    maxLength: 1000,
                    minLines: 2,
                    maxLines: 4,
                    decoration: const InputDecoration(
                      labelText: 'Votre avis (facultatif)',
                      hintText: 'Qu avez-vous pense de ce produit ?',
                    ),
                  ),
                  if (_error != null) Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                  Align(
                    alignment: Alignment.centerRight,
                    child: FilledButton.icon(
                      onPressed: _rating == 0 || _sending ? null : _submit,
                      icon: _sending
                          ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(Icons.send_rounded),
                      label: const Text('Envoyer mon avis'),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
