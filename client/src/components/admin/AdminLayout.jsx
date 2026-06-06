import React, { useState } from "react";
import { useQuery } from "@tanstack/react-query";
import { Sidebar } from "../../layout/sidebar";
import Header from "./Header";
import CommonLoader from "../common/CommonLoader";
import { CalendarProvider } from "../../contexts/CalendarContext";
import { useCalendar } from "../../contexts/CalendarContext";
import TasksCalendarView from "../../pages/newComponents/TasksCalendarView";
import { useLocation } from "wouter";

// ✅ Yeh INNER component hai — CalendarProvider ke ANDAR render hoga
function AdminLayoutInner({ children, user, sidebarCollapsed, sidebarOpen, setSidebarOpen, toggleSidebar, handleLogout, userRole }) {
  const { showCalendar } = useCalendar();
  const [, navigate] = useLocation();

  return (
    <div className="flex min-h-screen overflow-hidden">
      <div className={`
        ${sidebarOpen ? "translate-x-0 w-[280px]" : "-translate-x-full"} 
        lg:translate-x-0
        fixed top-0 left-0 bottom-0 z-50
        transition-all duration-300 flex-shrink-0
      `}>
        <Sidebar
          role={userRole}
          onLogout={handleLogout}
          setSidebarOpen={setSidebarOpen}
          onCollapsedChange={() => {}}
          defaultCollapsed={false}
          showToggle={true}
          className="h-full"
        />
      </div>

      <div
        className={`fixed inset-0 bg-black transition-opacity duration-300 z-40 lg:hidden ${
          sidebarOpen ? "opacity-50 pointer-events-auto" : "opacity-0 pointer-events-none"
        }`}
        onClick={() => setSidebarOpen(false)}
      />

      <div className={`flex-1 flex flex-col overflow-hidden w-full min-h-screen bg-gray-50 transition-all duration-300 ${
        sidebarCollapsed ? "lg:ml-16" : "lg:ml-[280px]"
      }`}>
        <Header
          onMenuClick={toggleSidebar}
          onSidebarToggle={toggleSidebar}
          sidebarOpen={sidebarOpen}
          user={user}
        />

        <main className="flex-1 overflow-auto bg-gray-50 pt-16">
          <div className="min-h-full bg-gray-50">
            {showCalendar && (
              <div className="bg-white border border-gray-200 shadow-sm mx-4 mt-2 rounded-md">
                <TasksCalendarView
                  tasks={[]}
                  onTaskClick={(task) => navigate(`/tasks/${task._id || task.id}`)}
                  onClose={() => {}}
                  onDateSelect={() => {}}
                  onDueDateFilter={() => {}}
                />
              </div>
            )}
            {children}
          </div>
        </main>
      </div>
    </div>
  );
}

// ✅ Yeh OUTER component hai — CalendarProvider wrap karta hai
export function AdminLayout({ children }) {
  const [sidebarOpen, setSidebarOpen] = useState(false);
  const [sidebarCollapsed, setSidebarCollapsed] = useState(false);

  const { data: user, isLoading } = useQuery({
    queryKey: ["/api/auth/me"],
    enabled: !!localStorage.getItem("token"),
    retry: false,
  });

  const toggleSidebar = () => setSidebarOpen(!sidebarOpen);
  const handleLogout = () => {
    localStorage.removeItem("token");
    window.location.href = "/login";
  };

  const activeRole = user?.activeRole || user?.role?.[0];
  const userRole = activeRole?.toLowerCase();

  if (isLoading) {
    return (
      <div className="min-h-screen bg-gray-100 flex items-center justify-center">
        <CommonLoader variant="spinner" size="lg" color="text-indigo-600" />
      </div>
    );
  }

  if (userRole === "super_admin" || userRole === "superadmin") {
    window.location.href = "/superadmin";
    return null;
  }

  return (
    <CalendarProvider>
      <AdminLayoutInner
        user={user}
        sidebarCollapsed={sidebarCollapsed}
        sidebarOpen={sidebarOpen}
        setSidebarOpen={setSidebarOpen}
        toggleSidebar={toggleSidebar}
        handleLogout={handleLogout}
        userRole={userRole}
      >
        {children}
      </AdminLayoutInner>
    </CalendarProvider>
  );
}