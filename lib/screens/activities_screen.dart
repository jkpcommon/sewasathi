import 'package:flutter/material.dart';

class ActivitiesScreen extends StatelessWidget {
  const ActivitiesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.all(12),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Jagadguru Shri Kripalu Ji Maharaj',
              style: textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Jagadguru Shri Kripalu Ji Maharaj (1922–2013) was a modern saint, scholar, and teacher of bhakti, recognised as the fifth original Jagadguru by the Kashi Vidvat Parishat. '
              'He is revered as Bhaktiyog-Ras-Avatār, a divine personality who revealed the path of attaining God through pure devotional love.',
              style: textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),

            Text(
              'Early life',
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'He was born on 5 October 1922 in Mangarh (now known as Kripalu Dham Mangarh) in Pratapgarh district, Uttar Pradesh, to devout Brahmin parents, Bhagwati Devi and Lalta Prasad Tripathi. '
              'From childhood he showed extraordinary memory, scriptural interest, and deep devotion to Radha–Krishna.',
              style: textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),

            Text(
              'Jagadguru title',
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'In the mid‑1950s he gave extensive discourses on the Vedas, Upanishads, Gita, Brahma Sutras and Bhāgavatam in Kashi (Varanasi). '
              'Impressed by his scriptural mastery and ability to reconcile different philosophies, the scholars of Kashi Vidvat Parishat invited him to speak for several days. '
              'On Makar Sankranti, 14 January 1957, they conferred upon him the title of Jagadguru – world teacher – and further honoured him with titles such as Jagadguruttam and Samanvaya Āchārya.',
              style: textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),

            Text(
              'Teachings – Kripalu Bhaktiyog Tattvadarshan',
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'His philosophy, often called Jagadguru Kripalu Bhaktiyog Tattvadarshan, explains that the jīvātmā is an eternal part of God and longs only for divine bliss. '
              'This bliss is attained by wholehearted surrender of the mind to God and Guru, and by receiving divine grace. '
              'Following the saints of the bhakti tradition, he taught that bhakti – selfless love for Shri Radha Krishna – is superior to mere karma or jñāna, because true devotion naturally brings both divine knowledge and detachment from the world.',
              style: textTheme.bodyMedium,
            ),
            const SizedBox(height: 8),
            Text(
              'He emphasised roopdhyan meditation – lovingly remembering the divine form of God even while performing daily duties – and the importance of keeping saintly association (satsang) while avoiding negative influences (kusang).',
              style: textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),

            Text(
              'Life of preaching and kirtan',
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'For many years after receiving the Jagadguru title, he travelled throughout India delivering month‑long series of talks that drew large crowds. '
              'He personally trained many renunciant preachers (pracharaks), both male and female, who continue to spread his teachings in India and abroad. '
              'He composed thousands of bhajans and kirtans that express the moods of devotion, humility, separation and divine love for Radha–Krishna.',
              style: textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),

            Text(
              'Major literary works',
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '• Prem Ras Siddhant – a philosophical work presenting the essence of the scriptures and the “philosophy of divine love”.\n'
              '• Prem Ras Madira – 1008 devotional pads revealing different rasas of Radha–Krishna and the path of bhakti.\n'
              '• Braj Ras Madhuri (Parts 1–4), Yugal Shatak, Yugal Rasa, Yugal Madhuri, Bhakti Shatak, Radha Govind Geet, Shyama Shyam Geet, Krishna Dwadashi, Radha Trayodashi and many others, which are beloved sources for kirtan in JKP and across the world.',
              style: textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),

            Text(
              'Temples established',
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Jagadguru Shri Kripalu Ji Maharaj inspired and established several major temples as centres of devotion and service:',
              style: textTheme.bodyMedium,
            ),
            const SizedBox(height: 4),
            Text(
              '• Prem Mandir, Vrindavan – a grand marble temple dedicated to Shri Radha Krishna, famous for its intricate carvings, devotional programmes and light‑and‑sound shows.\n'
              '• Bhakti Mandir, Kripalu Dham Mangarh – located at his birthplace, dedicated to Radha–Krishna and Sita–Ram, and known for its unique granite‑pillar architecture.\n'
              '• Kirti Mandir, Barsana – the only temple focused on Kirti Maiya, the mother of Shri Radha Rani, featuring the special deity of baby Radha in her mother’s lap.',
              style: textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),

            Text(
              'Women’s education and social service',
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Through Jagadguru Kripalu Parishat he promoted free, high‑quality education for girls and women in rural Uttar Pradesh, establishing institutions such as Kripalu Balika Primary School, Kripalu Balika Intermediate College and Kripalu Mahila Mahavidyalaya. '
              'JKP also runs charitable hospitals and many humanitarian projects serving the poor and needy.',
              style: textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),

            Text(
              'Legacy',
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Jagadguru Shri Kripalu Ji Maharaj left his body in 2013. His kirtans, literature, temples and institutions continue to guide seekers on the path of Radha‑Krishna bhakti throughout the world. '
              'This brief life sketch is based on publicly available biographies, including the Kripalu Maharaj article on Wikipedia.',
              style: textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}
