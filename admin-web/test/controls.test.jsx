// Explicitly mocked component tests: no live backend/Firebase traffic.
import React from 'react';
import {it, expect, vi, beforeEach} from 'vitest';
import {render, screen, fireEvent, waitFor} from '@testing-library/react';
import ConfirmDialog from '../src/components/ConfirmDialog';
import DataTable from '../src/components/DataTable';
import Marketplace from '../src/pages/Marketplace';
import Users from '../src/pages/Users';
import Login from '../src/pages/Login';
import Settings from '../src/pages/Settings';
import CommunicationPage from '../src/pages/CommunicationPage';
const mocks = vi.hoisted(() => ({
 adminApi: {getPendingListings:vi.fn(),approveListing:vi.fn(),rejectListing:vi.fn(),delistListing:vi.fn(),getUsers:vi.fn(),activateUser:vi.fn(),suspendUser:vi.fn(),createAdmin:vi.fn(),deleteAdmin:vi.fn(),broadcastNotification:vi.fn()},
 marketplaceApi:{getListings:vi.fn()},orderApi:{getOrders:vi.fn()},paymentApi:{getTransactions:vi.fn()},notificationApi:{getNotifications:vi.fn()},authApi:{firebaseLogin:vi.fn(),updateMe:vi.fn(),changePassword:vi.fn()},signIn:vi.fn()
}));
vi.mock('../src/api',()=>mocks);
vi.mock('../src/firebase',()=>({auth:{currentUser:null},signInWithEmailAndPassword:mocks.signIn}));
beforeEach(()=>{vi.resetAllMocks();vi.spyOn(window,'alert').mockImplementation(()=>{});vi.spyOn(console,'error').mockImplementation(()=>{});localStorage.clear();});
it('confirmation validates, prevents duplicate/cancel while pending, retains failed reason',async()=>{
 let reject;const confirm=vi.fn(()=>new Promise((_,r)=>{reject=r;}));const close=vi.fn();
 render(<ConfirmDialog isOpen onConfirm={confirm} onClose={close} requireReason/>);
 const input=screen.getByRole('textbox');fireEvent.change(input,{target:{value:'   '}});
 expect(screen.getByRole('button',{name:'Confirm'})).toBeDisabled();
 fireEvent.change(input,{target:{value:'  Incorrect price  '}});
 const button=screen.getByRole('button',{name:'Confirm'});fireEvent.click(button);fireEvent.click(button);
 expect(confirm).toHaveBeenCalledExactlyOnceWith('Incorrect price');expect(screen.getByRole('button',{name:'Cancel'})).toBeDisabled();
 expect(screen.getByRole('button',{name:'Close confirmation'})).toBeDisabled();
 reject(new Error('Try again'));expect(await screen.findByRole('alert')).toHaveTextContent('Try again');expect(input).toHaveValue('  Incorrect price  ');
 fireEvent.click(screen.getByRole('button',{name:'Cancel'}));expect(close).toHaveBeenCalledOnce();
});
it('table search/filter/sort/page/refresh change observable state; shrinking data clamps page',()=>{
 const data=Array.from({length:21},(_,i)=>({id:i,name:`Farmer ${i}`,role:i===0?'BUYER':'FARMER'}));const refresh=vi.fn(),click=vi.fn();
 const props={columns:[{key:'name',title:'Name'}],data,onRefresh:refresh,onRowClick:click,filters:[{key:'role',label:'Role',options:[{value:'BUYER',label:'Buyer'}]}]};
 const {rerender}=render(<DataTable {...props}/>);fireEvent.click(screen.getByRole('button',{name:'Next page'}));expect(screen.getByText('Farmer 10')).toBeInTheDocument();
 rerender(<DataTable {...props} data={data.slice(0,1)}/>);expect(screen.getByText('Farmer 0')).toBeInTheDocument();
 fireEvent.change(screen.getByRole('textbox'),{target:{value:'  Farmer 0  '}});expect(screen.getByText('Farmer 0')).toBeInTheDocument();
 fireEvent.click(screen.getByText('Farmer 0'));expect(click).toHaveBeenCalledWith(data[0]);
 fireEvent.change(screen.getAllByRole('combobox')[0],{target:{value:'BUYER'}});expect(screen.getByText('Farmer 0')).toBeInTheDocument();
 fireEvent.click(screen.getByText('Name'));fireEvent.click(screen.getByRole('button',{name:'Refresh'}));expect(refresh).toHaveBeenCalledOnce();
});
it('admin login exchanges Firebase token, invokes success and displays failure',async()=>{
 const success=vi.fn();mocks.signIn.mockResolvedValue({user:{getIdToken:async()=> 'test-token'}});mocks.authApi.firebaseLogin.mockResolvedValue({role:'ADMIN'});
 const {container}=render(<Login onLoginSuccess={success}/>);const email=container.querySelector('input[type=email]'),password=container.querySelector('input[type=password]');
 expect(email).toHaveValue('');expect(password).toHaveValue('');fireEvent.change(email,{target:{value:'admin@example.test'}});fireEvent.change(password,{target:{value:'password123'}});
 fireEvent.submit(container.querySelector('form'));await waitFor(()=>expect(success).toHaveBeenCalled());expect(mocks.authApi.firebaseLogin).toHaveBeenCalledWith('test-token');
 mocks.signIn.mockRejectedValue(new Error('Offline'));fireEvent.submit(container.querySelector('form'));expect(await screen.findByText('Offline')).toBeInTheDocument();
});
it('listing approve/reject execute mutations, refresh and retain failed rejection for retry',async()=>{
 mocks.adminApi.getPendingListings.mockResolvedValue({results:[{public_id:'l1',title:'Wheat',status:'PENDING_APPROVAL',price:'10',quantity:'2'}]});render(<Marketplace/>);
 const approve=await screen.findByRole('button',{name:'Approve'});fireEvent.click(approve);fireEvent.click(approve);await waitFor(()=>expect(mocks.adminApi.approveListing).toHaveBeenCalledExactlyOnceWith('l1'));
 await waitFor(()=>expect(mocks.adminApi.getPendingListings).toHaveBeenCalledTimes(2));fireEvent.click(screen.getByRole('button',{name:'Reject'}));
 fireEvent.change(screen.getByRole('textbox',{name:'Reason'}),{target:{value:' Bad details '}});mocks.adminApi.rejectListing.mockRejectedValueOnce(new Error('Offline'));
 fireEvent.click(screen.getByRole('button',{name:'Reject Listing'}));await waitFor(()=>expect(mocks.adminApi.rejectListing).toHaveBeenCalledWith('l1','Bad details'));
 await waitFor(()=>expect(screen.getByRole('button',{name:'Reject Listing'})).toBeEnabled());expect(screen.getByRole('textbox',{name:'Reason'})).toHaveValue(' Bad details ');
 fireEvent.click(screen.getByRole('button',{name:'Reject Listing'}));await waitFor(()=>expect(screen.queryByRole('textbox',{name:'Reason'})).not.toBeInTheDocument());
});
it('settings rejects whitespace/mismatch and saves trimmed name',async()=>{
 mocks.authApi.updateMe.mockResolvedValue({full_name:'Ali'});const updated=vi.fn();const {container}=render(<Settings user={{full_name:'Admin'}} onUpdateUser={updated}/>);
 const name=container.querySelector('input[type=text]');fireEvent.change(name,{target:{value:'   '}});fireEvent.submit(container.querySelector('form'));expect(mocks.authApi.updateMe).not.toHaveBeenCalled();
 expect(screen.getByText('Enter a name between 1 and 150 characters.')).toBeInTheDocument();fireEvent.change(name,{target:{value:' Ali '}});fireEvent.submit(container.querySelector('form'));
 await waitFor(()=>expect(updated).toHaveBeenCalledWith({full_name:'Ali'}));expect(mocks.authApi.updateMe).toHaveBeenCalledWith({full_name:'Ali'});
 const pw=container.querySelectorAll('input[type=password]');fireEvent.change(pw[1],{target:{value:'abcdef'}});fireEvent.change(pw[2],{target:{value:'abcdeg'}});fireEvent.submit(container.querySelectorAll('form')[1]);
 expect(screen.getByText('New password and confirmation do not match.')).toBeInTheDocument();expect(mocks.authApi.changePassword).not.toHaveBeenCalled();
});
it('user search and suspension confirmation mutate selected account',async()=>{
 localStorage.setItem('admin_user',JSON.stringify({role:'SUPER_ADMIN',email:'root@example.test'}));
 mocks.adminApi.getUsers.mockResolvedValue({results:[{public_id:'u1',full_name:'Farmer Ali',email:'ali@example.test',role:'FARMER',is_active:true,matched:true}],matched_users:[]});render(<Users/>);await screen.findByText('Farmer Ali');
 fireEvent.change(screen.getByRole('textbox'),{target:{value:'Ali'}});fireEvent.click(screen.getByRole('button',{name:/suspend/i}));fireEvent.click(screen.getAllByRole('button',{name:/suspend/i}).at(-1));await waitFor(()=>expect(mocks.adminApi.suspendUser).toHaveBeenCalledWith('u1'));
});
it('broadcast rejects whitespace and submits once with trimmed content',async()=>{
 mocks.notificationApi.getNotifications.mockResolvedValue({results:[]});mocks.adminApi.broadcastNotification.mockResolvedValue({detail:'Sent'});const {container}=render(<CommunicationPage/>);
 fireEvent.click(screen.getByRole('button',{name:/broadcast/i}));const form=container.querySelector('form'),subject=form.querySelector('input'),body=form.querySelector('textarea');
 fireEvent.change(subject,{target:{value:'   '}});fireEvent.change(body,{target:{value:'   '}});fireEvent.submit(form);expect(mocks.adminApi.broadcastNotification).not.toHaveBeenCalled();
 fireEvent.change(subject,{target:{value:' Weather '}});fireEvent.change(body,{target:{value:' Rain expected '}});fireEvent.submit(form);fireEvent.submit(form);
 await waitFor(()=>expect(mocks.adminApi.broadcastNotification).toHaveBeenCalledExactlyOnceWith({title:'Weather',body:'Rain expected',type:'SYSTEM',target_role:'ALL'}));
});
