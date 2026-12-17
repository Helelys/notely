import '../models/app_settings.dart';
import '../models/note_summary.dart';
import 'search_matcher.dart';

/// Ordena notas conforme a preferência, mantendo notas fixadas no topo.
List<NoteSummary> sortNoteSummaries(
  Iterable<NoteSummary> notes,
  NoteSortOption option,
) {
  final list = notes.toList();
  list.sort((a, b) => compareNoteSummaries(a, b, option));
  return list;
}

int compareNoteSummaries(
  NoteSummary a,
  NoteSummary b,
  NoteSortOption option,
) {
  if (a.isPinned != b.isPinned) return a.isPinned ? -1 : 1;

  final primary = switch (option) {
    NoteSortOption.updatedDesc => b.updatedAt.compareTo(a.updatedAt),
    NoteSortOption.updatedAsc => a.updatedAt.compareTo(b.updatedAt),
    NoteSortOption.createdDesc => b.createdAt.compareTo(a.createdAt),
    NoteSortOption.titleAsc =>
      normalizeForSearch(a.title).compareTo(normalizeForSearch(b.title)),
  };
  if (primary != 0) return primary;

  if (option != NoteSortOption.updatedDesc) {
    final updated = b.updatedAt.compareTo(a.updatedAt);
    if (updated != 0) return updated;
  }
  return b.id.compareTo(a.id);
}
