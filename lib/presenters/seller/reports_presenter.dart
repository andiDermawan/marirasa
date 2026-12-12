import 'package:ui_marirasa/data/seller_repository.dart';
import 'package:ui_marirasa/models/models.dart';
import 'package:ui_marirasa/presenters/base_presenter.dart';

abstract class ReportsView {
  void showLoading();
  void hideLoading();
  void showReportData(SellerSalesReport report);
  void showPeriods(List<String> periods, String selectedPeriod);
  void showError(String message);
}

class ReportsPresenter extends BasePresenter<ReportsView> {
  final SellerRepository _sellerRepo;
  final List<String> periods = [
    'Hari Ini',
    'Minggu Ini',
    'Bulan Ini',
    'Pilih Tanggal',
  ];
  String selectedPeriod = 'Hari Ini';

  ReportsPresenter({SellerRepository? sellerRepo})
    : _sellerRepo = sellerRepo ?? SellerRepository();

  Future<void> loadReport() async {
    view?.showLoading();
    try {
      final report = await _sellerRepo.getSalesReport(selectedPeriod);
      view?.hideLoading();
      view?.showPeriods(periods, selectedPeriod);
      view?.showReportData(report);
    } catch (_) {
      view?.hideLoading();
      view?.showError('Gagal memuat laporan penjualan');
    }
  }

  void onPeriodSelected(String period) {
    selectedPeriod = period;
    loadReport();
  }
}
