import 'package:flutter/widgets.dart';
import 'package:memories/business/adding_memory.dart';
import 'package:memories/business/dark.dart';
import 'package:memories/business/editing_memory.dart';
import 'package:memories/business/locking_mechanism.dart';
import 'package:memories/business/medias_and_tags.dart';
import 'package:memories/business/memories.dart';
import 'package:memories/business/memory_detail.dart';
import 'package:memories/business/searching.dart';
import 'package:memories/business/user_profile.dart';
import 'package:memories/features/settings/settings_screen.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../services/package_info.dart';

extension DependencyInjection on BuildContext {
  AddingMemory get memoryAdder => addingMemoryProvider(this);
  Dark get dark => darkProvider(this);
  EditingMemory get editMemoryBloc => editingMemoryProvider(this);
  LockingMechanism get lockingMechanism => lockingMechanismProvider(this);
  MediasAndTags get mediasAndTagsState => mediasAndTagsProvider(this);
  Memories get memories => memoriesProvider(this);
  MemoryDetail get memoryDetail => memoryDetailProvider(this);
  Searching get searching => searchingProvider(this);
  UserProfile get userProfile => userProfileProvider(this);
  EditProfile get editProfile => editProfileProvider(this);
  PackageInfo get packageInfo => packageInfoProvider(this);
}
