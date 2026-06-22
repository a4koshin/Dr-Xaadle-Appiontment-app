import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../models/prescription_model.dart';
import '../services/prescription_service.dart';
import 'provider_error_helper.dart';

class MedicationDraft {
  MedicationDraft({
    required this.name,
    required this.dosage,
    required this.frequency,
    required this.duration,
    this.notes,
  });

  final String name;
  final String dosage;
  final String frequency;
  final String duration;
  final String? notes;

  Map<String, dynamic> toBody() {
    final body = <String, dynamic>{
      'name': name,
      'dosage': dosage,
      'frequency': frequency,
      'duration': duration,
    };

    if (notes != null && notes!.isNotEmpty) {
      body['notes'] = notes;
    }

    return body;
  }
}

/// Holds prescription data, draft, and PDF download state.
class PrescriptionProvider extends ChangeNotifier {
  PrescriptionProvider({required this.prescriptionService});

  final PrescriptionService prescriptionService;

  PrescriptionModel? currentPrescription;
  Uint8List? pdfBytes;
  bool isDownloadingPdf = false;
  bool isLoading = false;
  String? errorMessage;

  String draftDiagnosis = '';
  String draftInstructions = '';
  List<MedicationDraft> draftMedications = [];

  void clearPrescription() {
    currentPrescription = null;
    pdfBytes = null;
    errorMessage = null;
    notifyListeners();
  }

  void clearPrescriptionDraft() {
    draftDiagnosis = '';
    draftInstructions = '';
    draftMedications = [];
    errorMessage = null;
    notifyListeners();
  }

  void setDraftDiagnosis(String value) {
    draftDiagnosis = value;
    notifyListeners();
  }

  void setDraftInstructions(String value) {
    draftInstructions = value;
    notifyListeners();
  }

  void addMedicationDraft(MedicationDraft medication) {
    draftMedications.add(medication);
    notifyListeners();
  }

  void removeMedicationDraft(int index) {
    if (index < 0 || index >= draftMedications.length) {
      return;
    }
    draftMedications.removeAt(index);
    notifyListeners();
  }

  Future<bool> loadPrescription(String appointmentId) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      currentPrescription = await prescriptionService.getPrescription(
        appointmentId,
      );
      isLoading = false;
      notifyListeners();
      return true;
    } catch (error) {
      isLoading = false;
      errorMessage = getProviderErrorMessage(error);
      notifyListeners();
      return false;
    }
  }

  Future<bool> createPrescription(String appointmentId) async {
    if (draftDiagnosis.trim().isEmpty) {
      errorMessage = 'Diagnosis is required.';
      notifyListeners();
      return false;
    }

    if (draftMedications.isEmpty) {
      errorMessage = 'Add at least one medication.';
      notifyListeners();
      return false;
    }

    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final medications = <Map<String, dynamic>>[];
      for (final medication in draftMedications) {
        medications.add(medication.toBody());
      }

      currentPrescription = await prescriptionService.createPrescription(
        appointmentId: appointmentId,
        diagnosis: draftDiagnosis.trim(),
        instructions: draftInstructions.trim(),
        medications: medications,
      );

      clearPrescriptionDraft();
      isLoading = false;
      notifyListeners();
      return true;
    } catch (error) {
      isLoading = false;
      errorMessage = getProviderErrorMessage(error);
      notifyListeners();
      return false;
    }
  }

  Future<bool> downloadPdf(String appointmentId) async {
    isDownloadingPdf = true;
    errorMessage = null;
    notifyListeners();

    try {
      pdfBytes = await prescriptionService.downloadPdf(appointmentId);
      isDownloadingPdf = false;
      notifyListeners();
      return true;
    } catch (error) {
      isDownloadingPdf = false;
      errorMessage = getProviderErrorMessage(error);
      notifyListeners();
      return false;
    }
  }
}
