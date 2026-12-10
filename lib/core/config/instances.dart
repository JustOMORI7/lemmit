class RecommendedInstance {
  const RecommendedInstance({
    required this.name,
    required this.url,
    required this.description,
  });

  final String name;
  final String url;
  final String description;
}

/// A short, opinionated list shown on the connection screen. Users can always
/// enter any other HTTPS Lemmy instance.
const recommendedInstances = <RecommendedInstance>[
  RecommendedInstance(
    name: 'Lemmy.World',
    url: 'https://lemmy.world',
    description: 'General-purpose, large and well federated',
  ),
  RecommendedInstance(
    name: 'lemmy.zip',
    url: 'https://lemmy.zip',
    description: 'General-purpose community',
  ),
  RecommendedInstance(
    name: 'Programming.dev',
    url: 'https://programming.dev',
    description: 'Software development and technology',
  ),
  RecommendedInstance(
    name: 'sh.itjust.works',
    url: 'https://sh.itjust.works',
    description: 'General-purpose instance',
  ),
];
