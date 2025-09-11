mergeInto(LibraryManager.library, {
  __dlopen_js: function() {
    console.log("stubbed dlopen");
    return 1;
  }
});
