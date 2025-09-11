mergeInto(LibraryManager.library, {
  force_dlopen_stub: function() {
    return 1; // dummy
  },
  __dlopen_js: function(filename, flag) {
    // Return a fake handle - MuJoCo just needs non-null
    return 1;
  },
  __dlsym_js: function(handle, symbol) {
    var name = UTF8ToString(symbol);
    // Try to find the GL function in the Module
    if (name.startsWith('gl') || name.startsWith('GL')) {
      if (typeof GL !== 'undefined' && GL[name]) {
        return GL[name];
      }
      if (Module['_' + name]) {
        return Module['_' + name];
      }
      if (Module.ctx && Module.ctx[name]) {
        return Module.ctx[name];
      }
    }
    // Return a dummy function pointer for unknown symbols
    return 1;
  },
  __dlclose_js: function(handle) {
    // No-op - nothing to close
    return 0;
  },
  __dlerror_js: function() {
    return 0; // No error
  }
});

