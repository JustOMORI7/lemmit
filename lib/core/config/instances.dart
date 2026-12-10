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
    description: l.recommendationLargeFederated,
  ),
  RecommendedInstance(
    name: 'lemmy.zip',
    url: 'https://lemmy.zip',
    description: l.recommendationGeneralCommunity,
  ),
  RecommendedInstance(
    name: 'Programming.dev',
    url: 'https://programming.dev',
    description: l.recommendationSoftware,
  ),
  RecommendedInstance(
    name: 'sh.itjust.works',
    url: 'https://sh.itjust.works',
    description: l.recommendationGeneralInstance,
  ),
];
