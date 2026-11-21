enum CarSort {
  recommended('createTime', 'desc'),
  priceAsc('price', 'asc'),
  priceDesc('price', 'desc'),
  nameAsc('brand', 'asc');

  const CarSort(this.sortBy, this.sortDirection);

  final String sortBy;
  final String sortDirection;
}
