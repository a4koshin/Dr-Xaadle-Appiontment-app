import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../design/app_colors.dart';
import '../../design/app_text_styles.dart';
import '../../models/doctor_service_model.dart';
import '../../state/doctor_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_error_box.dart';
import '../../widgets/app_loading_spinner.dart';
import '../../widgets/app_text_field.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class ServicesManagerScreen extends StatefulWidget {
  const ServicesManagerScreen({super.key});

  @override
  State<ServicesManagerScreen> createState() => _ServicesManagerScreenState();
}

class _ServicesManagerScreenState extends State<ServicesManagerScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<DoctorProvider>().loadServices();
    });
  }

  Future<void> _showServiceDialog({DoctorServiceModel? service}) async {
    final titleController = TextEditingController(text: service?.title ?? '');
    final durationController = TextEditingController(
      text: service?.durationMin.toString() ?? '30',
    );
    final descriptionController = TextEditingController(
      text: service?.description ?? '',
    );

    final shouldSave = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(service == null ? 'Add service' : 'Edit service'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppTextField(
                  controller: titleController,
                  label: 'Title',
                  hint: 'e.g. General consultation',
                ),
                SizedBox(height: 12.h),
                AppTextField(
                  controller: durationController,
                  label: 'Duration (minutes)',
                  keyboardType: TextInputType.number,
                ),
                SizedBox(height: 12.h),
                AppTextField(
                  controller: descriptionController,
                  label: 'Description (optional)',
                  maxLines: 3,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Save'),
            ),
          ],
        );
      },
    );

    if (shouldSave != true || !mounted) {
      titleController.dispose();
      durationController.dispose();
      descriptionController.dispose();
      return;
    }

    final title = titleController.text.trim();
    final duration = int.tryParse(durationController.text.trim()) ?? 30;
    final description = descriptionController.text.trim();

    titleController.dispose();
    durationController.dispose();
    descriptionController.dispose();

    if (title.isEmpty) {
      return;
    }

    final doctorProvider = context.read<DoctorProvider>();
    if (service == null) {
      await doctorProvider.createService(
        title: title,
        durationMin: duration,
        description: description.isEmpty ? null : description,
      );
    } else {
      await doctorProvider.updateService(service.id, {
        'title': title,
        'durationMin': duration,
        'description': description.isEmpty ? null : description,
      });
    }
  }

  Future<void> _deleteService(DoctorServiceModel service) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Delete service'),
          content: Text('Remove "${service.title}"?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirmed == true && mounted) {
      await context.read<DoctorProvider>().deleteService(service.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        title: const Text('Services manager'),
      ),
      body: Consumer<DoctorProvider>(
        builder: (context, doctorProvider, child) {
          if (doctorProvider.isLoading && doctorProvider.services.isEmpty) {
            return const AppLoadingSpinner(message: 'Loading services...');
          }

          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: EdgeInsets.all(20.w),
                  children: [
                    if (doctorProvider.errorMessage != null)
                      Padding(
                        padding: EdgeInsets.only(bottom: 16.h),
                        child: AppErrorBox(
                          message: doctorProvider.errorMessage!,
                        ),
                      ),
                    if (doctorProvider.services.isEmpty)
                      Text(
                        'No services yet. Add your first consultation service.',
                        style: AppTextStyles.bodySmall,
                      )
                    else
                      ...doctorProvider.services.map((service) {
                        return Container(
                          margin: EdgeInsets.only(bottom: 10.h),
                          padding: EdgeInsets.all(14.w),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(12.r),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      service.title,
                                      style: AppTextStyles.label,
                                    ),
                                    SizedBox(height: 4.h),
                                    Text(
                                      '${service.durationMin} min',
                                      style: AppTextStyles.bodySmall,
                                    ),
                                    if (service.description != null) ...[
                                      SizedBox(height: 4.h),
                                      Text(
                                        service.description!,
                                        style: AppTextStyles.caption,
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              IconButton(
                                onPressed: () {
                                  _showServiceDialog(service: service);
                                },
                                icon: const Icon(Icons.edit_outlined),
                              ),
                              IconButton(
                                onPressed: () {
                                  _deleteService(service);
                                },
                                icon: const Icon(Icons.delete_outline_rounded),
                              ),
                            ],
                          ),
                        );
                      }),
                  ],
                ),
              ),
              Padding(
                padding: EdgeInsets.all(20.w),
                child: AppButton(
                  label: 'Add service',
                  icon: Icons.add_rounded,
                  onPressed: () => _showServiceDialog(),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
