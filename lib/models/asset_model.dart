class Asset {
  final int? assetId;
  final String? assetName;
  final String? editors;
  final String? kirtanName;
  final String? assetType;
  final String? locations;
  final String? artist;
  final String? assetStatus;
  final String? priority;
  final String? publishedPlatform;
  final DateTime? date;
  final String? qcStatus;
  final String? remarks;
  final String? kirtanCode;
  final String? publishedStatus;
  final String? taskId;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  Asset({
    this.assetId,
    this.assetName,
    this.editors,
    this.kirtanName,
    this.assetType,
    this.locations,
    this.artist,
    this.assetStatus,
    this.priority,
    this.publishedPlatform,
    this.date,
    this.qcStatus,
    this.remarks,
    this.kirtanCode,
    this.publishedStatus,
    this.taskId,
    this.createdAt,
    this.updatedAt,
  });

  factory Asset.fromJson(Map<String, dynamic> json) {
    return Asset(
      assetId:
          json['assetid'] is int
              ? json['assetid']
              : int.tryParse(json['assetid']?.toString() ?? ''),
      assetName: json['asset_name']?.toString(),
      editors: json['editors']?.toString(),
      kirtanName: json['Kirtan_name']?.toString(),
      assetType: json['asset_type']?.toString(),
      locations: json['locations']?.toString(),
      artist: json['Artist']?.toString(),
      assetStatus: json['Asset_status']?.toString(),
      priority: json['priority']?.toString(),
      publishedPlatform: json['published_platform']?.toString(),
      date:
          json['date'] != null
              ? DateTime.tryParse(json['date'].toString())
              : null,
      qcStatus: json['QC_status']?.toString(),
      remarks: json['remarks']?.toString(),
      kirtanCode: json['kirtan_code']?.toString(),
      publishedStatus: json['Published_status']?.toString(),
      taskId: json['Task_id']?.toString(),
      createdAt:
          json['created_at'] != null
              ? DateTime.tryParse(json['created_at'].toString())
              : null,
      updatedAt:
          json['updated_at'] != null
              ? DateTime.tryParse(json['updated_at'].toString())
              : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (assetId != null) 'assetid': assetId,
      if (assetName != null) 'asset_name': assetName,
      if (editors != null) 'editors': editors,
      if (kirtanName != null) 'Kirtan_name': kirtanName,
      if (assetType != null) 'asset_type': assetType,
      if (locations != null) 'locations': locations,
      if (artist != null) 'Artist': artist,
      if (assetStatus != null) 'Asset_status': assetStatus,
      if (priority != null) 'priority': priority,
      if (publishedPlatform != null) 'published_platform': publishedPlatform,
      if (date != null)
        'date':
            '${date!.year}-${date!.month.toString().padLeft(2, '0')}-${date!.day.toString().padLeft(2, '0')}',
      if (qcStatus != null) 'QC_status': qcStatus,
      if (remarks != null) 'remarks': remarks,
      if (kirtanCode != null) 'kirtan_code': kirtanCode,
      if (publishedStatus != null) 'Published_status': publishedStatus,
      if (taskId != null) 'Task_id': taskId,
    };
  }
}
