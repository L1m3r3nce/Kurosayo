import 'package:dio/dio.dart';

/// jsdelivr 主域 cdn.jsdelivr.net 走 Cloudflare, 国内直连常被重置导致源列表/脚本
/// 更新失败。jsdelivr 官方备用 CDN 域名直连可用 (2026-12 实测), 按此顺序回退。
const jsdelivrMirrorHosts = [
  'fastly.jsdelivr.net',
  'gcore.jsdelivr.net',
  'testingcf.jsdelivr.net',
];

/// GET 拉取字符串响应; URL 命中 cdn.jsdelivr.net 时自动回退镜像域名重试,
/// 非 jsdelivr 的 URL 行为与 dio.get 一致 (单次, 不引入额外重试).
Future<Response<String>> getStringWithJsdelivrFallback(
  Dio dio,
  String url, {
  CancelToken? cancelToken,
  void Function(int received, int total)? onReceiveProgress,
}) async {
  final candidates = <String>{
    url,
    for (final host in jsdelivrMirrorHosts)
      url.replaceFirst('cdn.jsdelivr.net', host),
  }.toList();
  Object? lastError;
  for (final candidate in candidates) {
    try {
      return await dio.get<String>(
        candidate,
        cancelToken: cancelToken,
        options: Options(
          responseType: ResponseType.plain,
          headers: {'cache-time': 'no'},
        ),
        onReceiveProgress: onReceiveProgress,
      );
    } on DioException catch (e) {
      if (cancelToken?.isCancelled == true) rethrow;
      lastError = e;
    } catch (e) {
      lastError = e;
    }
  }
  throw lastError!;
}
