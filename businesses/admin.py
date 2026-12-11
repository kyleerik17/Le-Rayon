from django.contrib import admin
from .models import Business, Membership

class MembershipInline(admin.TabularInline):
    model = Membership
    extra = 0

@admin.register(Business)
class BusinessAdmin(admin.ModelAdmin):
    list_display = ("name", "owner", "currency", "is_active", "created_at")
    search_fields = ("name", "owner__email")
    inlines = [MembershipInline]

@admin.register(Membership)
class MembershipAdmin(admin.ModelAdmin):
    list_display = ("business", "user", "role", "is_active")
    list_filter = ("role", "is_active")
    search_fields = ("business__name", "user__email")
