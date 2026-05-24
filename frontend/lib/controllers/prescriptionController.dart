import 'package:get/get.dart';
import '../data/repositories/prescriptionRepository.dart';
import '../data/models/prescriptionModel.dart';
import '../app/routes/appRoutes.dart';

class PrescriptionController extends GetxController {
  final PrescriptionRepository _repository = PrescriptionRepository();

  final isLoading = false.obs;
  final isSubmitting = false.obs;
  final errorMessage = ''.obs;

  final prescription = Rxn<PrescriptionModel>();

  // Write prescription form fields
  final diagnosis = ''.obs;
  final instructions = ''.obs;
  final medications = <Map<String, dynamic>>[].obs;

  // Single medication form fields
  final medicationName = ''.obs;
  final medicationDosage = ''.obs;
  final medicationFrequency = ''.obs;
  final medicationDuration = ''.obs;
  final medicationNotes = ''.obs;

  Future<void> fetchPrescription(String appointmentId) async {
    isLoading.value = true;
    errorMessage.value = '';

    try {
      final res = await _repository.getPrescription(appointmentId);
      prescription.value = PrescriptionModel.fromJson(res['data']);
    } catch (e) {
      errorMessage.value = _parseError(e);
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> createPrescription(String appointmentId) async {
    isSubmitting.value = true;
    errorMessage.value = '';

    try {
      if (medications.isEmpty) {
        errorMessage.value = 'Add at least one medication.';
        return;
      }

      final res = await _repository.createPrescription(
        appointmentId: appointmentId,
        diagnosis: diagnosis.value,
        instructions: instructions.value.isEmpty ? null : instructions.value,
        medications: medications,
      );

      prescription.value = PrescriptionModel.fromJson(res['data']);

      Get.snackbar(
        'Success',
        'Prescription sent to patient.',
        snackPosition: SnackPosition.BOTTOM,
      );

      Get.offAllNamed(AppRoutes.doctorHome);
    } catch (e) {
      errorMessage.value = _parseError(e);
    } finally {
      isSubmitting.value = false;
    }
  }

  void addMedication() {
    if (medicationName.value.isEmpty ||
        medicationDosage.value.isEmpty ||
        medicationFrequency.value.isEmpty ||
        medicationDuration.value.isEmpty) {
      errorMessage.value = 'Fill all medication fields.';
      return;
    }

    medications.add({
      'name': medicationName.value,
      'dosage': medicationDosage.value,
      'frequency': medicationFrequency.value,
      'duration': medicationDuration.value,
      if (medicationNotes.value.isNotEmpty) 'notes': medicationNotes.value,
    });

    clearMedicationForm();
  }

  void removeMedication(int index) {
    medications.removeAt(index);
  }

  void clearMedicationForm() {
    medicationName.value = '';
    medicationDosage.value = '';
    medicationFrequency.value = '';
    medicationDuration.value = '';
    medicationNotes.value = '';
  }

  void clearPrescriptionForm() {
    diagnosis.value = '';
    instructions.value = '';
    medications.clear();
    clearMedicationForm();
  }

  void setDiagnosis(String value) => diagnosis.value = value;
  void setInstructions(String value) => instructions.value = value;
  void setMedicationName(String value) => medicationName.value = value;
  void setMedicationDosage(String value) => medicationDosage.value = value;
  void setMedicationFrequency(String value) =>
      medicationFrequency.value = value;
  void setMedicationDuration(String value) => medicationDuration.value = value;
  void setMedicationNotes(String value) => medicationNotes.value = value;

  String _parseError(dynamic e) {
    try {
      return e.response?.data['message'] ?? 'Something went wrong.';
    } catch (_) {
      return 'Something went wrong. Please try again.';
    }
  }
}
