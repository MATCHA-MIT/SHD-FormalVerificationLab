#include <stdio.h>
#include <vpi_user.h>

static void zero_regs(vpiHandle module_handle) {
    vpiHandle reg_iter, reg_handle;
    s_vpi_value zero_val;
    zero_val.format = vpiIntVal;
    zero_val.value.integer = 0;

    reg_iter = vpi_iterate(vpiReg, module_handle);
    if (!reg_iter) return;

    while ((reg_handle = vpi_scan(reg_iter))) {
        vpi_put_value(reg_handle, &zero_val, NULL, vpiNoDelay);
    }
    // vpi_free_object(reg_iter);
}

static void zero_module_iterate(vpiHandle module_iter) {
    vpiHandle module_handle, sub_module_iter;
    while ((module_handle = vpi_scan(module_iter))) {
        zero_regs(module_handle);
        sub_module_iter = vpi_iterate(vpiModule, module_handle);
        if (sub_module_iter) {
            zero_module_iterate(sub_module_iter);
        }
    }
}

static int zeroall_call(char * user_data) {
    vpiHandle top_iter = vpi_iterate(vpiModule, NULL);
    if (top_iter) {
        zero_module_iterate(top_iter);
    }
    return 0;
}

static int zeroall_compile(char * user_data) { return 0; }


void zeroall_register() {
    s_vpi_systf_data tf_data;

    tf_data.type      = vpiSysTask;
    tf_data.tfname    = "$zeroall";
    tf_data.calltf    = zeroall_call;
    tf_data.compiletf = zeroall_compile;
    tf_data.sizetf    = NULL;
    tf_data.user_data = NULL;
    vpi_register_systf(&tf_data);
}

void (*vlog_startup_routines[])() = {
    zeroall_register,
    0
};